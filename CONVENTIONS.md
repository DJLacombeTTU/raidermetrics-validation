# CONVENTIONS.md: design conventions for raidermetrics analyses

These conventions apply to every analysis in the module. Each analysis spec cites the sections it relies on and records any exception, with its reason. Engineering rules (build, tests, Git, data) are in CLAUDE.md and are not repeated here.

## 1. Audiences

The module serves two groups: students moving from Stata to R, and R users who have never used Stata. Every number an analysis reports must be reproducible in both Stata and R, and the documentation must show how.

## 2. Choosing a convention

1. Where Stata and common R practice agree, follow both.
2. Where R has no single default but Stata has one, match Stata. Name the method by its name in the literature or in R (HC1, HC3, CR1, observed information), and give the Stata command alongside in the documentation.
3. Where a default in either tool would mislead a student, depart from both. Examples: treating probability weights as frequency weights, merging outcome codes without notice, and reporting estimates that the data do not identify (perfect prediction). Each departure is recorded in the analysis spec and in the message the user sees. From 1.5.0, the raidermetrics Reference Manual gives the departures from Stata's conventions in its Appendix C ("Correspondence with Stata"); each analysis's limitations in the Limitations section of its chapter, and those every analysis shares, with what is out of scope, in Chapter 3; and each analysis's known behaviors in its chapter's Messages section and in Chapter 24 ("Messages"). The specific comparisons with Stata's and R's behavior that 1.4.1's list gave, which Appendix C states only in general, remain in the README at `release-1.4.1` ("Known behaviors and limitations").
4. A convention changes only by the owner's decision, recorded in Section 9 with its date. Existing analyses are then updated, or the exception is noted in their specs.

*Note (D5b, 2026-12-08):* item 3's list of places changed when the README became a short front page in 1.5.0. It is updated again after the manual phase that adds the README facts the manual lacks (MANUAL_SPEC.md Section 26.11).

*Note (D5c, 2026-12-08):* item 3 now names the Reference Manual's Limitations sections and Chapter 3, which D5c added from one source (`manual/limits.yaml`). The pointer to the README at `release-1.4.1` stays, narrowed to what the manual does not hold: the specific comparisons with Stata's and R's behavior (MANUAL_SPEC.md Section 28).

## 3. Inference

- Linear models: t statistics with n - k degrees of freedom, or G - 1 when clustered. The model test is a Wald F using the selected variance estimator.
- Maximum-likelihood models: z statistics, including when clustered. The model test is a likelihood-ratio chi-squared under model-based standard errors and a Wald chi-squared otherwise.
- The finite-sample multiplier for each standard-error type follows Stata for that estimator. Where R's default already gives Stata's multiplier, that is Section 2.1: `sandwich::vcovCL()` defaults to G/(G - 1) x (n - 1)/(n - k) (CR1) for `lm` and to G/(G - 1) for `glm`, which are Stata's multipliers for linear regression and for logit and probit (for probit the bread still differs; see below). Otherwise it is Section 2.2: no `sandwich::vcovHC()` type gives Stata's n/(n - 1) for maximum-likelihood models, so it is applied to HC0 by hand. The spec states the formula, and the table footnote names it.
- Variance estimators use the observed-information Hessian, including as the bread of robust and clustered estimators. Where standard R tools use the expected information and the two differ (for example, probit), the R reference computes the observed information directly.
- The package's estimator converges more tightly than Stata's defaults. Reference fits in Stata and R use tolerances tight enough that convergence error is below 1e-8 relative, and the spec records those tolerances.
- Every table states the standard-error type, its finite-sample adjustment, and the distribution and degrees of freedom used, in a footnote.
- When a test cannot be computed (for example, a rank-deficient variance matrix), the cell is blank and a footnote says why.
- A blank cell follows R's convention for a value that does not apply, as in `print.anova()`, which leaves the F and p cells of the residual row empty: the cell is empty, not "." or NaN. The jamovi layer writes an empty string, which jamovi 2.7.41 and 28.14 both show as an empty cell; jamovi shows a missing value (NA) as ".".

## 4. Data handling

- Listwise deletion across every variable in the model, with a Notice giving the number of rows dropped.
- An infinite value (±Inf), in any variable the analysis uses, is treated as missing: the row is dropped by listwise deletion, and an INFO Notice names each variable that held such values and the number of rows. jamovi's LN() of zero gives minus infinity.
- Factors use treatment contrasts with the first level present in the estimation sample as the reference, as lm() does. A footnote names the reference level of each factor.
- Perfectly collinear terms are shown as omitted, dropping the same term `lm()` would drop, with a Notice.
- The outcome must already be in the form the model defines. Anything else is rejected with a message saying what form is required. The module never recodes an outcome on its own.
- Outcome levels follow R: numeric levels in value order, with the larger value as the default event. This is what `glm()` does with a factor made by `factor()`, which sorts numeric codes, whatever order jamovi lists the levels in. (jamovi lists an integer variable set to Nominal with its levels sorted by value, ascending or descending as the first two distinct values from the top run, not in order of first appearance: observed in jamovi 2.7.41 from probed columns, not read from source. No result the UI suite checks depends on it: where the order changes a result, the item sets it with `reorder_levels`, and the runner confirms the order.) With text levels the default event is the second level as listed. A level the user chooses is used as chosen.
- In R a misspelled event level would be an error. Here a level that is not a level of the outcome falls back to the default event, with an INFO Notice, because jamovi keeps a stale level in the Event level box after the outcome changes.
- When the data do not identify a parameter (for example, perfect prediction), the analysis either handles it by a documented rule with a Notice or rejects the model. It never reports estimates the likelihood does not identify.
- Weights are probability weights, entered in the analysis's own Weights box. Degrees of freedom count rows, not the sum of weights. Zero and negative weights are dropped, each with a Notice giving the count. jamovi's data-level (frequency) weights are not used, and a Notice points to the Weights box.
- Under probability weights the likelihood is a pseudo-likelihood. Standard-error types that are not defined for probability weights are rejected (model-based standard errors in every analysis, and HC3 in linear regression). Statistics used for inference or model comparison that require a true likelihood (AIC, BIC, likelihood-ratio tests) are hidden, with a footnote saying why. Descriptive ratios such as pseudo R² are shown, with a footnote that they are computed from the pseudo-likelihood.
- When standard errors are clustered and there are fewer than 30 clusters, a WARNING says that clustered standard errors may understate uncertainty.

## 5. Messages and labels

- Messages, Notices and footnotes are in plain American English, say what happened and what to do, and never name other software. Comparisons with Stata and R belong in the documentation.
- Labels use neutral names or the literature's names. Where Stata's and R's names for the same quantity differ, the documentation gives both.
- A fit statistic is labeled "Log pseudolikelihood" only when probability weights are set. Otherwise it is "Log likelihood", whatever the standard-error type.
- **A table with no rows is hidden, and its explanation is an INFO Notice,** given only when the table's checkbox is on (for example Predictive Margins with no factors). This holds even where the table never had a footnote: an empty table is never shown. Tables that share the reason share one Notice, given when any of their checkboxes is on (the two marginal-effects tables with no predictors). A table with no checkbox gives its Notice whenever it is hidden (Ordered Regression's Coefficients with no predictors). jamovi draws no footnotes on a table with no rows: in jamovi 2.7.41 the client draws such a table as one blank row with an empty footer (`<tbody><tr><td colspan="4">&nbsp;</td></tr></tbody><tfoot></tfoot>`), although jmvcore sends the table as visible with its notes. Evidence: COUNT_SPEC C5's development run of `clickthrough_poissonreg.yaml` (2026-11-04, item 11: the frequency table's footnote came back empty) and the suite's probe on that table (`uitest/probe.mjs`, the table's HTML read in jamovi 2.7.41). Shared helper: `layer_empty_table()` in `R/layer_common.R`.

## 6. Bridges to Stata and R

Every analysis provides:

1. a Stata equivalence table (spec, and the README until 1.4.1; from 1.5.0 the raidermetrics Reference Manual's Appendix C, "Correspondence with Stata", gives the commands behind each analysis);
2. a "Relation to R defaults" table (spec, and the README until 1.4.1; `R_EQUIVALENTS.md` from 1.5.0), with every R entry verified by running R, not recalled;
3. a syntax-mode call that reproduces the results when run in R with the package installed;
4. where practical, an "R equivalent" output block: code that reproduces the results using standard R packages, plus short base-R code where those packages do not match (for example, the observed-information bread for probit). The blocks are in `R_EQUIVALENTS.md` from 1.5.0 (the README until 1.4.1), and the tests run that code there and check that it reproduces the tables. An analysis without the block records why in its spec.

## 7. Validation

Every analysis is validated in the same way:

- an exploratory Stata do-file settles Stata's behavior before the spec is written;
- three independent implementations agree: Stata, an R reference built on standard packages, and the package's own base-R estimator, which shares no code with either;
- the R reference relies on no default that has not been verified; each one it relies on is listed in the spec's "Relation to R defaults" table;
- one decision rule, fixed before any comparison runs: relative difference at most 1e-6, with an absolute fallback (1e-8, or 1e-10 for p-values) only when the reference value is below 1e-6 in magnitude;
  - **covariance matrices** (amended 2026-11-04): the diagonal elements are judged by that rule. An off-diagonal element passes when |V_Stata,ij − V_R,ij| / sqrt(V_R,ii V_R,jj) ≤ 1e-6, its difference on the correlation scale, with the diagonal taken from the R reference. In the package's tests the diagonal is the reference's being compared against. The reason: an off-diagonal element judged on its own scale fails on rounding when it is small next to the diagonals. In the count regression grid, the MEM covariances from Stata's numerically differentiated `margins` differ from the analytic ones by at most 5.0e-11, against elements of 5e-6 to 1.4e-5, so by up to 3.6e-6 relative. On the correlation scale they differ by at most 1.3e-8 (COUNT_SPEC Section 4, "C2 Stage A result"). The rule applies to every comparison and to the package's tests from C3 on. Earlier pipelines passed the stricter rule and are not rerun;
- reference files are immutable;
- a Monte Carlo study whose design exercises every standard-error type the analysis offers, including clustering and weights where supported, requires the package and the R reference to agree on every confidence-interval indicator; nominal coverage is reported but is not a pass condition;
- a fresh-clone verification runs for each version;
- a click-through runs in both jamovi series the library builds for.

Click-throughs are automated by the UI suite in both series, with expected values computed from the estimator or the references. The owner reviews the contact sheet.

**Rerun comparisons.** A gate or a fresh-clone check reruns a pipeline into a scratch folder and compares each output with the committed file:
1. **Byte identity** (SHA-256) where the output is deterministic, every Monte Carlo indicator file included.
2. **Equality in value** for the classes each specification's "Rerunning the pipeline" subsection lists:
   - the `.dta` header timestamps and Stata's padding;
   - the references' dated notes;
   - the `.omv` zip dates;
   - Stata's timing rows;
   - the `log using` logs' path, time and save lines, and the run times do-files print (28, 30 and 31: MULTINOMIAL_SPEC Section 4).
3. **The R3 numerics class** (the owner, 2026-11-14, restated after the R7 gate of 1.0.0). It applies only for a known cause that changed the module's arithmetic in its last bits, as R3 of 1.0.0 did (F1's Wald statistics on the correlation scale, F2's diagonal scaling of the panel's normal equations, F7's scaled Hausman difference).
   - **The rule:** a module-computed value, in an output written by the package's own code, agrees when |rerun − committed| ≤ 1e-12 + 1e-10 × |committed|.
   - **Never** for references, Stata's or other packages' outputs, counts, ranks, degrees of freedom, blank or omitted cells, labels, text, or Monte Carlo decisions (indicators, rejection, coverage, convergence). Those match exactly.
   - **A text cell holding several numbers** is compared number by number (the R7 gate's judgment J2).
   - **The class lasts until the outputs are regenerated.** Once the regenerated outputs are committed, a gate on unchanged code expects byte identity or the value classes in item 2. The 1.0.0 outputs were regenerated at R8 (2026-11-14; RELEASE_1_0_PLAN.md Section 6, "R8 result"): the 16 files the R7 gate placed in this class or accepted.
   - **One accepted file is not wholly inside the restated rule.** In the R7 gate, 10 cells of `73_coverage_mc_panel_stats.csv` exceeded the class as first written (1e-10 relative, with 1e-12 absolute only where the committed value is 0). The owner accepted that file as equal in value. Under the restated rule 8 of the 10 pass. The other two, one pair at file lines 13588 and 13594, differ by 4.29e-12 against a bound of 1.87e-12 (a committed value of 0.00866), so their acceptance rests on the owner's decision of 2026-11-14, not on the rule.

**The serial-number scan.** A Stata do-file run in batch mode writes its own log, `<file>.log`, to the repository root (git-ignored, CLAUDE.md), and that log's banner holds the license's serial number and the licensee's name and organization. After the batch runs of a phase or a verification, and before the logs are deleted, scan for them without ever displaying them. Stata's output is never printed to the terminal, including in tests of the scan or of a do-file's hash check: it goes to a file, which is scanned as below and deleted. (On 2026-11-03 a test of the `brant` hash check printed a batch log, banner included, to the terminal.)
1. Read the values into variables from the batch logs' banners: the serial number from the line `Serial number:`, the licensee from the line `Licensed to:` and the organization from the line below it. Never print a value, in the terminal, in a file or in a report; print only lengths and counts.
2. Search for each value as a fixed string, not a pattern: in every file of the working tree outside `.git` (the batch logs themselves excepted), in every scratch or output folder of the run, in every blob of every revision (`git grep -F -l -e <value> $(git rev-list --all)`), and in the commit messages and identities (`git log --all --format=%B` and `--format='%an %ae %cn %ce'`, piped to a fixed-string search). Search for the two banner lines whole as well.
3. Report the counts only. The serial number and the banner lines must have none. The licensee's name and organization also appear where the owner is named as the author (DESCRIPTION, README.md, the specs, `0000.yaml`, the commit identities); those are expected, so report them by file, never as banner lines.
4. Delete the batch logs.

**The home path in committed Stata logs** (the owner, 2026-12-05). A `log using` log committed to the repository has the Windows home folder (`C:\Users\<user>` or `C:/Users/<user>`) replaced by `%USERPROFILE%` before it is committed, on its path lines only (the `log:` header, the ado-path listing, the `which` lines), every other byte kept, so that no tracked file holds the user name. Rerun comparisons already treat those lines as equal in value (item 2 above). The 1.0.0 logs were cleaned on 2026-11-12 (RELEASE_1_0_PLAN.md Section 3.1); the 23 logs that pipelines 75 to 100 wrote after that were cleaned in 1.4.1, logs 87 and 89 when Q2 replaced them and the other 21 in Q3 (2026-12-05; PATCH_1_4_1_SPEC.md).

**The user-written Stata commands** (gologit2, oparallel and SPost13; from 1.2.0 also tobcm and xtserial). The do-files that use them read them from one ado folder, set by `validation/stata_ado_lib.do`, which each includes: the folder named by the environment variable `RAIDERMETRICS_STATA_ADO`, or, when it is unset, `%USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado`. It goes first on the ado-path. The commands are installed there by the setup in ORDINAL_SPEC.md ("Installing the commands on a new machine"), and tobcm and xtserial by the setup in DIAGNOSTICS_SPEC.md Section 10.0, never by a do-file. A do-file stops unless each command it uses is read from that folder and its `.ado` file has the SHA-256 that ORDINAL_SPEC.md (or, for tobcm and xtserial, DIAGNOSTICS_SPEC.md Section 10.0) records, so a reference is never computed with another version.

## 8. Shared building blocks

New analyses reuse the existing term keys, factor-level handling, weight handling, Notice helper and syntax quoting, rather than reimplementing them.

## 9. Decision log

| Date | Section | Decision |
|---|---|---|
| 2026-10-28 | All | Conventions adopted from the OLS pilot and the logit/probit L0 and L1 findings |
| 2026-10-28 | 5 | "Log pseudolikelihood" only under probability weights |
| 2026-10-28 | 6.4 | "R equivalent" block where practical, because probit needs hand-computed observed information |
| 2026-10-28 | 4 | Three amendments: standard-error types not defined for probability weights are rejected (model-based in every analysis, HC3 in linear regression); only likelihood statistics used for inference or model comparison are hidden under weights, while descriptive ratios such as pseudo R² are shown with a footnote; the reference level is the first level present in the estimation sample, as lm() does |
| 2026-10-28 | 4 | Clustered standard errors with fewer than 30 clusters: a WARNING that they may understate uncertainty (already issued by the OLS analysis since version 0.1, now a convention for every analysis) |
| 2026-10-28 | 3 | Blank cells are empty, following R (`print.anova()`): the jamovi layer writes "" rather than NA, which jamovi shows as "." |
| 2026-10-28 | 4 | Outcome levels follow R: numeric levels in value order, with the larger value as the default event; text levels default to the second level as listed |
| 2026-10-28 | 7 | Click-throughs automated by the UI suite (`uitest/`) in both series; expected values computed in R from the estimator or the references; the owner reviews the contact sheet |
| 2026-11-03 | 7 | Stata's output is never printed to the terminal, tests of the scan and of hash checks included: it goes to a file, which is scanned and deleted |
| 2026-11-04 | 5 | A table that would be shown with no rows is hidden, with an INFO Notice in place of its footnote (the owner's option A, module-wide): jamovi 2.7.41 draws no footnotes on a table with no rows (the probe of C5) |
| 2026-11-12 | 7 | The user-written Stata commands come from one ado folder, `RAIDERMETRICS_STATA_ADO` or the default tools folder (`validation/stata_ado_lib.do`), and a do-file stops unless each one's `.ado` file has the recorded SHA-256 (R4 of 1.0.0: O4, O5) |
| 2026-11-14 | 7 | Rerun comparisons written down (byte identity, the value classes, the R3 numerics class). The R3 class restated after the R7 gate of 1.0.0 as \|rerun − committed\| ≤ 1e-12 + 1e-10 × \|committed\|, for module-computed values and a known cause only, number by number in a text cell. The 1.0.0 outputs were regenerated at R8, so a gate on unchanged code expects byte identity or the value classes |
| 2026-11-17 | 4 | An infinite value (±Inf) in any variable an analysis uses is treated as missing, with an INFO Notice naming the variable and the number of rows; until 1.1.0 it was rejected. Interval bounds: −∞ in a lower bound and +∞ in an upper bound are open, as a missing bound; +∞ in a lower bound or −∞ in an upper bound is rejected (1.1.0, INTERACTIONS_SPEC.md Section 5.1; the owner, Stop 1, OD-4, 2026-11-14) |
| 2026-11-04 | 7 | The decision rule for covariance matrices: diagonal elements as before; off-diagonal elements on the correlation scale, \|V_Stata,ij − V_R,ij\| / sqrt(V_R,ii V_R,jj) ≤ 1e-6. Off-diagonal elements small next to the diagonals failed on rounding: `margins`' MEM covariances, 5.0e-11 absolute against elements of 5e-6 to 1.4e-5. Applies to every comparison and to the package's tests from C3; earlier pipelines passed the stricter rule and are not rerun |
| 2026-12-05 | 7 | A committed Stata log has its home path replaced by `%USERPROFILE%` before commit, on its path lines only, every other byte kept. Done for 1.0.0's logs on 2026-11-12 and, in 1.4.1, for the 23 logs of pipelines 75 to 100 (87 and 89 in Q2, the other 21 in Q3) |
