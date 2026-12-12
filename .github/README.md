# raidermetrics-validation

The evidence behind [raidermetrics](https://github.com/DJLacombeTTU/raidermetrics), the jamovi module and R package: each commit here is the full snapshot of one release, tagged `release-<version>` like the package's.

**What it holds**
- the package itself, identical to the package repository at the same tag;
- `validation/`: the numbered pipeline scripts (Stata do-files and R scripts), the reference values (never edited; each checked against `validation/reference/SHA256SUMS`) and the scripts' outputs;
- `tests/`: the test suite, which compares the module with those references;
- `uitest/`: the click-through suite, which drives jamovi itself;
- the design records: a specification for each analysis and each release (`*_SPEC.md`), `CONVENTIONS.md`, the release plans, `REVIEWERS.md` for the jamovi library's reviewers, and `CLAUDE.md`, the instructions the AI assistant worked under. Its commands and absolute paths are those of the author's Windows machine.

**Running the tests:** with R 4.5, jmvcore 2.7.35 (the version jamovi 2.7.41 bundles) and the packages in `validation/r_validation_packages.csv` (installed by `validation/00_setup_r_validation_lib.R`), run `testthat::test_local()` in the repository root.

**Rerunning a pipeline:** each specification's "Rerunning the pipeline" subsection gives the scripts in order. Set `RAIDERMETRICS_REF_DIR` to a scratch folder so that nothing is written to `validation/reference/`, and compare the outputs with the committed files. The do-files need Stata 19, and some need user-written commands at recorded versions ([`R_EQUIVALENTS.md`](../R_EQUIVALENTS.md), "For developers").

**How it was developed.** The module was written by Donald Lacombe with the assistance of Claude, an AI model developed by Anthropic. The author directed the design and approved every substantive decision, and every reported result was verified against Stata and against an independent R implementation. The development process, including the rules the work followed and the record of each decision, is documented in [`CLAUDE.md`](../CLAUDE.md), [`CONVENTIONS.md`](../CONVENTIONS.md) and the specifications (`*_SPEC.md`).

**Problems and questions** go to the package repository's [issue tracker](https://github.com/DJLacombeTTU/raidermetrics/issues).

GPL (>= 2); see [LICENSE](../LICENSE).

raidermetrics is implemented in R from the published econometric literature cited in its specifications. It contains no code copied or translated from Stata or from user-written Stata commands. Stata was used to compute reference results for validation; where a specification records that a Stata file was read, it was read to establish what Stata computes, and the module's code was written from the published method. Two diagnostic functions that had followed Stata's code, and the README's R examples that repeated them, were rewritten from the published methods in 1.4.1. Shapiro–Wilk above 5,000 observations follows R's own implementation (`swilk.c`, the R Core Team, GPL-2 or later), with attribution.

Stata is a registered trademark of StataCorp LLC. raidermetrics is independent of, and not affiliated with, sponsored by or endorsed by StataCorp.
