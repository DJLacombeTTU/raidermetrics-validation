# PUBLIC_RELEASE_PLAN.md: raidermetrics goes public (R9)

**Status:** R9a is done (2026-12-05). This plan and the local preparation are complete: the snapshots, the scans, the syntax round trip against today's jmvcore, and the build from the package snapshot (Section 9). **R9b, the GitHub steps (Section 6), is done through step 12 (2026-12-06),** with the owner's no-reply address and the decisions of Section 8 settled. **It published 1.4.1, not 1.4.0** (Section 8, the note after the table), in both repositories, which **stay private**: step 13 and the install check from the public repository are deferred to the manual's release, the owner's decision (Section 9.7).

**Read with:**
- `RELEASE_1_0_PLAN.md`: Section 3 (going public, the scans, R0's proposals), Section 3.1 (the owner's R9 decisions of 2026-11-12), Section 4.1, and the phase table's R9 and R10 rows;
- CLAUDE.md: "Version 1.1.0" (the open items R9 and R10, and the note of 2026-12-05), "The order of the work after 1.4.0" (under "Version 1.4.0"), and "Releasing a version";
- REVIEWERS.md.

`RELEASE_1_0_PLAN.md` is a plan file and is not edited. Where this plan changes what it says, the change is the owner's decision of 2026-12-05 (Section 1), recorded here and in CLAUDE.md.

---

## 1. What is settled

**The owner's decisions of 2026-12-05:**
1. **The order of the remaining work:** finalize the module (R9), then the user manual, then R10 (the jamovi library submission, the upstream reports and the debrief). The jamovi-release watch and the speed work are deferred: later, if at all.
2. **Two public repositories.** They replace the single public snapshot of `RELEASE_1_0_PLAN.md` Section 3.1, and settle the "option (b)" of 2026-11-17.
   - **`DJLacombeTTU/raidermetrics`:** the package files only. The jamovi library builds from it, and `remotes::install_github()` installs from it. It is refreshed from each release.
   - **`DJLacombeTTU/raidermetrics-validation`:** the full release snapshot (validation, specifications, the click-through suite, the documents), so the evidence stays public.
   - **This private repository** is renamed `DJLacombeTTU/raidermetrics-dev` and keeps its full history, unrewritten (Section 3.1 unchanged).
   - **Each public repository starts as a single initial commit,** authored with the owner's GitHub no-reply address, which the owner supplies at R9b.
3. **No folder cleanup.** The old gate clones, libraries and snapshots in `jamovi_dev\` stay.
4. **From the 1.4.0 release:** M2's ruling becomes a standing rule in "Releasing a version", step 2, with its conditions, and `uitest/README.md` gets the npm flag. Both were done in R9a.

**Unchanged from `RELEASE_1_0_PLAN.md` Section 3.1 (2026-11-12):**
- no history is rewritten or force-pushed;
- the order: **rename first, then create** the public repository named `raidermetrics`. GitHub redirects a renamed repository's old URL until a repository is created at that name: "If you create a new repository under your account in the future, do not reuse the original name of the renamed repository. If you do, redirects to the renamed repository will no longer work" (GitHub Docs, "Renaming a repository", read 2026-12-05);
- this clone's `origin` is set to the renamed repository after the rename;
- DESCRIPTION's `URL` and `BugReports`, and the README's `remotes::install_github("DJLacombeTTU/raidermetrics")`, stay as they are: they name the public package repository;
- the full scan runs on every public commit before it is pushed;
- nothing is renamed, created or pushed without the owner's approval at R9b.

**Who reads the two repositories:**
- the package repository: students and other users, R users installing with `remotes`, and the jamovi library's build server and reviewers;
- the validation repository: anyone checking how a number was obtained, and a future maintainer.

---

## 2. The two repositories, file by file

The source is the release tag, `release-1.4.0` (commit `c73d3e9`, tree of 1,248 files, all mode `100644`).

*Note (R9b, 2026-12-06):* the source is now `release-1.4.1` (commit `839aae7`), the patch release that followed the copying audit of 2026-12-05 (`PATCH_1_4_1_SPEC.md`). The counts in this section are 1.4.0's, as R9a measured them; R9b's counts at 1.4.1 are in Section 9.

### 2.1 `raidermetrics`: the package

| Path | Files | Why it is there | In the `.jmo` |
|---|---|---|---|
| `DESCRIPTION` | 1 | the package; `remotes` and the compiler read it | yes |
| `NAMESPACE` | 1 | the package | yes |
| `LICENSE` | 1 | the GPL-2 text; the compiler ships it (hard rule 7) | yes |
| `NEWS.md` | 1 | the changes by version; ships | yes |
| `README.md` | 1 | the front page; ships when built with R 4.6 (28.14) | 28.14 only |
| `R/` | 78 | the estimators and the jamovi layer, the generated `*.h.R` included | yes (as the installed package) |
| `jamovi/` | 46 | the analyses' YAML, `0000.yaml`, `js/` | yes (compiled) |
| `data/` | 10 | the bundled data sets (the Data Library) | yes |
| `.Rbuildignore` | 1 | keeps `R CMD build`, which `remotes` runs, to the package | no |
| `.gitattributes` | 1 | LF for the files the compiler copies byte for byte, so a Windows clone with `core.autocrlf=true` builds the same module | no |
| `.gitignore` | 1 | keeps `build/`, `dist/` and `*.jmo` out, as the library's rules ask | no |

**In all: 142 files, 3,582,030 bytes.** There is no `inst/` at `release-1.4.0`. The compiler creates an empty `inst/i18n` at every build, which Git does not track (seen in Part 4 of R9a and in the main clone).

**Left out:** `tests/`, `validation/`, `uitest/`, `.claude/`, CLAUDE.md, CONVENTIONS.md, REVIEWERS.md, the twelve specifications and the three plan files. They are in the validation repository.

**Three facts about the files kept:**
- **`.Rbuildignore`** names files this repository will not hold (the specifications, `validation`, `uitest`). That is harmless.
- **`.Rbuildignore` excludes `LICENSE`** (`^LICENSE$`), so the source tarball that `R CMD build` makes, and that `remotes::install_github()` installs by default, has no `LICENSE` file. DESCRIPTION's `License: GPL (>= 2)` names a standard license that needs no file. The `.jmo` has `LICENSE`, because the compiler ignores `.Rbuildignore`. This plan proposes no change (D-9).
- **DESCRIPTION's `Suggests: testthat` and `Config/testthat/*` fields** stay. They ship, so changing them is a change for a later release. They are harmless without `tests/`.

**`tests/` (D-2).** As they stand, the tests cannot run in a package-only repository:
- `tests/testthat/helper-references.R` stops the whole suite when `haven` is missing, and `haven` is deliberately not in DESCRIPTION;
- its `validation_path()` stops with "Validation file not found" when `validation/` is absent;
- the parity, edge and plot tests read `validation/reference/`, `validation/data/` and `validation/output/` through it, in at least 25 test files and 9 helpers;
- the R-equivalent tests read the README's blocks and load packages from the validation library;
- the syntax round trip reads `validation/data/*.csv` and `uitest/read_omv.R`.

So `testthat::test_local()` would stop while loading the helpers, and `R CMD check` would fail. The recommendation is to leave `tests/` out: the validation repository holds the tests together with everything they read, and its front page says how to run them. A self-contained subset that skips without `validation/` is possible, but it is a change in `tests/` for a later release, with its own gate.

### 2.2 `raidermetrics-validation`: the full snapshot

**The whole tree of `release-1.4.0`:** 1,248 files, 648,336,528 bytes. The package files are included and identical, so a clone runs the tests, the pipelines and the click-through suite exactly as this repository does.

| Part | Files | Size |
|---|---|---|
| `validation/` | 860 | 635.3 MB: `reference/` 311 files, 217.2 MB; `output/` 223, 399.3 MB; `data/` 62, 15.7 MB; `exploration/` 75, 0.7 MB; 187 numbered and library scripts |
| `tests/` | 195 | 5.4 MB (170 test files, 17 helpers, `setup.R`, 7 fixtures) |
| `uitest/` | 31 | 1.2 MB |
| the package (Section 2.1) | 142 | 3.6 MB |
| Markdown documents (CLAUDE.md, CONVENTIONS.md, REVIEWERS.md, 12 specifications, 3 plans) | 18 | 3.4 MB (the README and NEWS counted with the package) |
| `.claude/` | 2 | `settings.json` and `hooks/protect-reference.sh` |

**`.claude/` (D-3).** The two files are the hook that blocks an edit under `validation/reference/`: hard rule 1's guard. They hold no personal data: the scan found one literal `C:\\Users\\...` in a comment, a placeholder.
- **The case for including them:** they are part of the record of how the work was done. CLAUDE.md, which is public by PILOT L224's decision, refers to them.
- **The case against:** they are tool configuration. A Claude Code user who opens a clone gets the hook active. That is harmless: it only refuses edits to the references.

The recommendation is to include them.

**Never in either repository** (never tracked; `RELEASE_1_0_PLAN.md` Section 3): `.Rprofile`, `data-private/`, `.claude/skills/`, `.claude/settings.local.json`, `build/`, `*.jmo`, the root `*.log` batch logs, `uitest/results/`, `node_modules/`.

**The size is within GitHub's limits** (GitHub Docs, read 2026-12-05):
- GitHub warns above 50 MiB for one file and blocks above 100 MiB. The largest file is 45.1 MB (`validation/output/92c_compare_plot_grids.csv`); four files exceed 25 MB, and none exceeds 50 MB.
- The tree compresses to about 121 MB (gzip -6 of the tar), well under the 2 GB limit on one push.
- GitHub recommends repositories "ideally less than 1 GB". Each later release adds only the files it changes.

### 2.3 The snapshots equal the release, byte for byte

**Line endings.** `git archive` applies the checkout's line-ending conversion. With this machine's `core.autocrlf=true` it wrote `R/ols.b.R` with CRLF: 17,061 bytes against the blob's 16,762. The snapshots are therefore made with `git -c core.autocrlf=false archive release-1.4.0 ...`.

**The check.** Every snapshot file's blob id (`git hash-object --no-filters`) equals the tag's: 142 of 142 and 1,248 of 1,248, 0 mismatches (R9a, Section 9.2).

**For R9b.** A public commit is checked in the same way. For the package repository, every blob id equals the tag's at the same path, and there are 142 entries. For the validation repository, the commit's tree id equals `release-1.4.0^{tree}`. That is one comparison, and it holds because every file is mode `100644`. If D-1 or D-5 adds or changes files, it becomes "equal except the listed paths".

---

## 3. Refreshing the public repositories at each release

**Where (D-13):** a new step 4 of "Releasing a version", **Publishing**. It comes after step 3's push, on the owner's word, from the release tag's commit. A patch release (standing rule 7) publishes the same way.

**How:**
1. **A publishing clone.** A fresh clone of `raidermetrics-dev` at the release tag, in a new folder under `jamovi_dev\` (one agent per clone; the main clone is not used).
2. **The package tree,** built from the tag without unpacking: `git ls-tree <tag> -- DESCRIPTION NAMESPACE LICENSE NEWS.md README.md R jamovi data .Rbuildignore .gitignore .gitattributes | git mktree`. This reuses the tag's own subtrees and blobs, so ids and modes are the release's. **The validation tree** is `<tag>^{tree}`.
3. **The scan** (R9a's, Section 9.2), on each tree unpacked with `core.autocrlf=false`, together with CONVENTIONS 7's scan and the commit message and identity. Any hit outside the expected list stops the publishing.
4. **The commit.** `git commit-tree <tree> -p <the public repository's current main> -m "raidermetrics <x.y.z>"`, with `GIT_AUTHOR_NAME`, `GIT_AUTHOR_EMAIL`, `GIT_COMMITTER_NAME` and `GIT_COMMITTER_EMAIL` set to the owner's name and no-reply address in the same command. At 1.4.0 there is no parent. **Each public repository thus gets one commit per release, on top of the last:** no history is rewritten, and nothing is force-pushed.
5. **The push:** `git push <public URL> <commit>:refs/heads/main`. A push sends only the objects reachable from the new commit, so nothing of the private history goes out.
6. **The tag:** an annotated tag `release-<x.y.z>` in each public repository, made in a fresh clone of it with the same identity, then pushed.
7. **The GitHub Release** on the package repository, with the release's `.jmo` files for 2.7.41 and 28.14 attached (D-12).

**The check** (tested once in R9a, Section 9.5). A fresh clone of the pushed package repository builds and installs into 2.7.41 (hard rules 2 and 7). Its `.jmo` is compared with release step 3's `main` build:
- the entries, as a set and in order;
- each entry's bytes, with exactly the build-stamp classes allowed to differ:
  - `jamovi.yaml` and `jamovi-full.yaml`: the `build-time` line;
  - `DESCRIPTION`: the `Built:` line;
  - `Meta/package.rds`: the `Built` field and element;
  - `R/raidermetrics.rdb` and `.rdx`, when the build folder differs: compared object by object, with only `.__NAMESPACE__.$path` differing.

Then `main`'s own build is installed again and `%APPDATA%\jamovi` is restored, as in R9a's Part 4. For the validation repository, the tree-id check of Section 2.3 is the check.

---

## 4. The links

**README.md** (500,800 bytes; 5,578 lines) has 150 Markdown links:
- 105 relative;
- 41 anchors within the README;
- 4 absolute: jamovi.org, `ssc-ng/archive`, the `mailto:` address, and `https://github.com/DJLacombeTTU/raidermetrics/issues`.

**In the package-only repository, 104 of the 105 relative links do not resolve.** They have 47 distinct targets. Of the 48 distinct relative targets, only `LICENSE` resolves there.

| Kind | Links | Distinct targets |
|---|---|---|
| Specifications and documents (CLAUDE.md, CONVENTIONS.md, the 12 specifications, the 3 plans, REVIEWERS.md) | 43 | 18 |
| `tests/testthat/test-*-r-equivalent.R` and `test-crosscheck-marginaleffects.R` | 43 | 11 |
| `validation/` scripts and the folder itself (10 scripts, `stata_ado_lib.do`, `validation/`) | 12 | 12 |
| `validation/exploration/` (4 scripts and the folder) | 5 | 5 |
| `uitest/README.md` | 1 | 1 |
| **In all** | **104** | **47** |

**The other files:**
- **NEWS.md** (346 lines) has no Markdown links. It names four files in code spans, which are not links.
- **REVIEWERS.md** is not in the package repository. Its one link, the issue tracker, is absolute and right.
- **The issue tracker link** in README and REVIEWERS names the public package repository, which is the right target once R9b has created it.

**Another reason the README matters:** GitHub truncates a README's content "beyond 500 KiB" (GitHub Docs, "About READMEs", read 2026-12-05). The README is 489.1 KiB, about 11 KiB under that limit, so modest growth would cut it off on GitHub's front page.

**The proposal (D-6), as a change for a later release,** since both files ship:
- **(a) Absolute links to the validation repository at the release tag:** `https://github.com/DJLacombeTTU/raidermetrics-validation/blob/release-<x.y.z>/<path>`, or `tree/` for a folder. A script at release step 1 writes them, so each link names the files of its own release. This is the recommendation.
- (b) Links to the validation repository's default branch. They have no version pin, and drift as files change.
- (c) Plain file names without links.

**Its release (D-8).** The owner decided on 2026-11-26 that the README becomes short once the manual exists, as the R9a prompt records; no file in the repository records that decision. So the link fix belongs with the manual's release. Most of the 104 links sit in the long sections the manual would take over ("How it was validated", "Stata equivalence", "Relation to R defaults", "For developers"). The R-equivalent tests read the README's blocks (`helper-readme-terms.R`, `helper-readme-grids.R` and the `test-*-r-equivalent.R` files), so moving those blocks changes `tests/` too.

**Until that release,** the package repository's description, its About box and the 1.4.0 Release notes point to the validation repository (Section 5, NEW TEXT 3 and 4).

---

## 5. The front pages

**At R9b the package repository's README is 1.4.0's,** unchanged: it ships, so changing it needs a release (D-8). Four of its sentences go stale when the repository becomes public:
- "Once this repository is public" (twice);
- "While the repository is private, this command fails for anyone without access to it";
- "Until then, from a copy of the repository's source folder".

They are harmless: the commands they introduce work. The side-load step says "Obtain `raidermetrics_1.4.0.jmo` from your instructor, or build it from source", and does not yet name the Releases page.

**The validation repository's front page (D-5).** GitHub shows the first README it finds: "the `.github` directory, then the repository's root directory, and finally the `docs` directory" (GitHub Docs, "About READMEs", read 2026-12-05). A `.github/README.md` is therefore the validation repository's front page, while the root README stays the package's. It never ships:
- the compiler skips names that start with `.`;
- `.Rbuildignore` already lists `^\.github$`;
- the package tree of Section 3 leaves it out.

It is committed in `raidermetrics-dev`. At 1.4.0 the validation tree is then `release-1.4.0`'s plus that one file; from the next release on, it is the tag's tree exactly.

**NEW TEXT 1: the package repository's short README, for the manual's release (a draft of its opening sections):**

> # raidermetrics
>
> Applied econometrics for jamovi: eleven analyses under an **Econometrics** menu (linear regression with robust and cluster-robust standard errors; binary, ordered, multinomial and fractional regression; Poisson and negative binomial regression with optional zero inflation; Tobit, truncated and interval regression; and linear panel regression), with Stata's conventions, marginal effects, margins, diagnostic tests and plots. Written for PhD econometrics courses at Texas Tech University.
>
> ## Installation
>
> - **From the jamovi library** (once the module is listed): in jamovi, **Modules > jamovi library**, then **raidermetrics**.
> - **Side-loading a `.jmo` file (Windows):** download the file for your jamovi series from this repository's [Releases page](https://github.com/DJLacombeTTU/raidermetrics/releases) (a `.jmo` works only on the operating system and the jamovi series it was built for), then in jamovi choose **Modules > jamovi library > Sideload** and select the file.
> - **In R:** `install.packages("remotes")`, then `remotes::install_github("DJLacombeTTU/raidermetrics")`. Every analysis runs in R from the code jamovi's syntax mode shows.
>
> ## Documentation
>
> The user manual is at <MANUAL LINK>. The changes in each version are in [NEWS.md](NEWS.md).
>
> ## How it was validated
>
> Every result was checked against Stata 19 and against an independent R implementation, under one decision rule fixed in advance. The scripts, the reference values, the test suite, the click-through suite and the design records are in [raidermetrics-validation](https://github.com/DJLacombeTTU/raidermetrics-validation), at the tag of each release.
>
> ## License and contact
>
> GPL (>= 2); see [LICENSE](LICENSE). Donald Lacombe, Texas Tech University. To report a problem, open an issue in this repository's [issue tracker](https://github.com/DJLacombeTTU/raidermetrics/issues).

**NEW TEXT 2: the validation repository's front page, `.github/README.md`:**

> # raidermetrics-validation
>
> The evidence behind [raidermetrics](https://github.com/DJLacombeTTU/raidermetrics), the jamovi module and R package: each commit here is the full snapshot of one release, tagged `release-<version>` like the package's.
>
> **What it holds**
> - the package itself, identical to the package repository at the same tag;
> - `validation/`: the numbered pipeline scripts (Stata do-files and R scripts), the reference values (never edited; each checked against `validation/reference/SHA256SUMS`) and the scripts' outputs;
> - `tests/`: the test suite, which compares the module with those references;
> - `uitest/`: the click-through suite, which drives jamovi itself;
> - the design records: a specification for each analysis and each release (`*_SPEC.md`), `CONVENTIONS.md`, the release plans, `REVIEWERS.md` for the jamovi library's reviewers, and `CLAUDE.md`, the instructions the AI assistant worked under. Its commands and absolute paths are those of the author's Windows machine.
>
> **Running the tests:** with R 4.5, jmvcore 2.7.35 (the version jamovi 2.7.41 bundles) and the packages in `validation/r_validation_packages.csv` (installed by `validation/00_setup_r_validation_lib.R`), run `testthat::test_local()` in the repository root.
>
> **Rerunning a pipeline:** each specification's "Rerunning the pipeline" subsection gives the scripts in order. Set `RAIDERMETRICS_REF_DIR` to a scratch folder so that nothing is written to `validation/reference/`, and compare the outputs with the committed files. The do-files need Stata 19, and some need user-written commands at recorded versions (the package README, "For developers").
>
> **Problems and questions** go to the package repository's [issue tracker](https://github.com/DJLacombeTTU/raidermetrics/issues).
>
> GPL (>= 2); see [LICENSE](LICENSE).

*Note (R9b, 2026-12-06):* under D-5 (a), `.github/README.md` holds NEW TEXT 2, followed by the owner's independence statement and the trademark notice (R9b's decisions 3 and 4; both verbatim in CLAUDE.md, "Version 1.4.1", "Stata in the public text"). One change to NEW TEXT 2, the owner's at R9b: the license link's target is `../LICENSE`, since GitHub resolves a relative link from the README's own folder, `.github/`.

**NEW TEXT 3: the repositories' descriptions and topics (GitHub's About box):**
- `raidermetrics`: "Applied econometrics for jamovi: eleven analyses with Stata's conventions, validated against Stata and R. Evidence: DJLacombeTTU/raidermetrics-validation". Topics: `jamovi`, `jamovi-module`, `econometrics`, `r-package`, `stata`, `regression`, `panel-data`, `teaching`.
- `raidermetrics-validation`: "Validation scripts, references, tests and design records behind the raidermetrics jamovi module, one snapshot per release". Topics: `jamovi`, `econometrics`, `validation`, `reproducibility`, `stata`.

**NEW TEXT 4: the 1.4.0 Release notes:**

> **raidermetrics 1.4.0**
>
> Adds to every analysis a Save section, which writes predicted values or residuals to the spreadsheet, and a button that opens a plot's values as data, with plot sizing and two plot fixes. The full list of changes is in [NEWS.md](https://github.com/DJLacombeTTU/raidermetrics/blob/release-1.4.0/NEWS.md).
>
> **Files:** a `.jmo` works only on the operating system and the jamovi series it was built for.
> - `raidermetrics_1.4.0_jamovi-2.7.41_windows.jmo`: jamovi 2.7.41 or later in the solid series, Windows. SHA-256 `<hash>`.
> - `raidermetrics_1.4.0_jamovi-28.14_windows.jmo`: jamovi 28.14 in the current series, Windows. SHA-256 `<hash>`.
>
> To install: in jamovi, **Modules > jamovi library > Sideload**, and select the file. To use the analyses in R instead: `remotes::install_github("DJLacombeTTU/raidermetrics")`.
>
> The validation behind this release is in [raidermetrics-validation at release-1.4.0](https://github.com/DJLacombeTTU/raidermetrics-validation/tree/release-1.4.0).

*Note (R9b, 2026-12-06):* NEW TEXT 4 is replaced by the owner's Release notes for 1.4.1, the first public release, word for word, with the two SHA-256 values filled in at step 11 (Section 9):

> **raidermetrics 1.4.1**
>
> The first public release of raidermetrics, a jamovi module and R package with eleven econometric analyses under an **Econometrics** menu. The changes in each version are in [NEWS.md](https://github.com/DJLacombeTTU/raidermetrics/blob/release-1.4.1/NEWS.md).
>
> **Files:** a `.jmo` works only on the operating system and the jamovi series it was built for.
> - `raidermetrics_1.4.1_jamovi-2.7.41_windows.jmo`: jamovi 2.7.41 or later in the solid series, Windows. SHA-256 `<hash>`.
> - `raidermetrics_1.4.1_jamovi-28.14_windows.jmo`: jamovi 28.14 in the current series, Windows. SHA-256 `<hash>`.
>
> To install: in jamovi, **Modules > jamovi library > Sideload**, and select the file. To use the analyses in R instead: `remotes::install_github("DJLacombeTTU/raidermetrics")`.
>
> The validation behind this release is in [raidermetrics-validation at release-1.4.1](https://github.com/DJLacombeTTU/raidermetrics-validation/tree/release-1.4.1).
>
> Stata is a registered trademark of StataCorp LLC. raidermetrics is independent of, and not affiliated with, sponsored by or endorsed by StataCorp.

**NEW TEXT 5: the README's public sections** (`RELEASE_1_0_PLAN.md` Section 3, item 3), proposals for the release that changes the README (D-8):
- **"Installation", side-load step 1:** "Download the `.jmo` file for your jamovi series from the package repository's [Releases page](https://github.com/DJLacombeTTU/raidermetrics/releases), or build it from source as described below." The library paragraph keeps its OWNER DECISION placeholder until R10.
- **"Running an analysis in R", item 1, and "Using the syntax in R":** drop "Once this repository is public", the sentence "While the repository is private, this command fails for anyone without access to it.", and the "Until then, from a copy of the repository's source folder" alternative. Keep the sentence on `upgrade = "never"`.
- **"Contact":** unchanged. It already names the issue tracker beside the e-mail address.
- **"For developers":** open it with "The records and tools behind the package are in the validation repository, [raidermetrics-validation](https://github.com/DJLacombeTTU/raidermetrics-validation), at the tag of each release; the paths below are relative to it." Its links become absolute links there (D-6).

---

## 6. The R9b steps, in order

*Note (R9b, 2026-12-06):* R9b runs these steps with `release-1.4.1` in place of `release-1.4.0` throughout, the validation tree as D-5 settles it, and the Release notes and `.jmo` files of Section 8's settlement. Its results go in Section 9.

*Note (R9b, end, 2026-12-06):* steps 1 to 12 and 14 are done (Section 9.7). **Step 13 is deferred** to the manual's release (the owner): the repositories stay private until that release's Publishing step has added its commit, whose README links resolve (D-6, D-8).

**Before any step:**
- the owner's word for R9b, and the no-reply address in the form `<id>+<user>@users.noreply.github.com`;
- the decisions of Section 8, D-1 above all;
- a preflight like R9a's Part 0: the refs, a clean clone, and no other session on it.

**`gh` is not installed on this machine** (R9a, Part 0). Git reaches GitHub through Git Credential Manager (`credential.helper=manager`). So the GitHub steps below are the owner's, in the web interface, unless the owner installs and authenticates the GitHub CLI (D-11). Where `gh` could do a step, its command is given.

| # | Step | Command or place | Check |
|---|---|---|---|
| 1 | **Rename** this repository to `raidermetrics-dev` | Web: the repository's Settings, General, Repository name. (`gh repo rename raidermetrics-dev --repo DJLacombeTTU/raidermetrics`) | `git ls-remote https://github.com/DJLacombeTTU/raidermetrics-dev.git` lists the same refs as `git ls-remote origin` did before |
| 2 | **Point `origin`** at it | `git remote set-url origin https://github.com/DJLacombeTTU/raidermetrics-dev.git` | `git remote -v`; `git ls-remote origin` equals the local `main`, `dev-1.4` and every `release-*` tag |
| 3 | **Create the two repositories, empty and private** (D-10). This ends the old URL's redirect (Section 1) | Web: New repository, owner DJLacombeTTU, names `raidermetrics` and `raidermetrics-validation`, Private, no README, license or `.gitignore`. (`gh repo create DJLacombeTTU/raidermetrics --private`, and the same for the other) | `git ls-remote` of each prints nothing and no error |
| 4 | **The publishing clone** | `git clone https://github.com/DJLacombeTTU/raidermetrics-dev.git` into a new folder `jamovi_dev\r9b_pub`, then `git checkout release-1.4.0` | HEAD `c73d3e9…`; `git status` clean |
| 5 | **The two trees** | Package: `git ls-tree release-1.4.0 -- DESCRIPTION NAMESPACE LICENSE NEWS.md README.md R jamovi data .Rbuildignore .gitignore .gitattributes \| git mktree`. Validation: `git rev-parse release-1.4.0^{tree}`, adjusted as D-1 and D-5 settle | 142 entries, each blob id equal to R9a's snapshot (`blobcheck.py`); the validation tree id equals the tag's, or differs only in the paths D-1 and D-5 name |
| 6 | **The scans** | R9a's `scan.py` on each tree unpacked with `core.autocrlf=false`, and CONVENTIONS 7's scan | the expected hits of Section 9.2 only (after D-1: no Windows user name) |
| 7 | **The two commits** | `git commit-tree <tree> -m "raidermetrics 1.4.0"`, with `GIT_AUTHOR_NAME="Donald Lacombe"`, `GIT_AUTHOR_EMAIL=<no-reply>`, and `GIT_COMMITTER_NAME` and `GIT_COMMITTER_EMAIL` the same, set in that command | `git cat-file -p <commit>`: no parent, author and committer the no-reply address; the message and identities pass the scan |
| 8 | **Push** each commit to its repository's `main` | `git push https://github.com/DJLacombeTTU/raidermetrics.git <pkg commit>:refs/heads/main`, and the same for the validation commit | `git ls-remote` shows `main` at each commit; fresh clones in a new folder `jamovi_dev\r9b_check` give `blobcheck.py` 0 mismatches and one commit each (`git log --format='%H %an %ae %cn %ce'`) |
| 9 | **The tags** | In each check clone: `git tag -a release-1.4.0 -m "raidermetrics 1.4.0"`, with the tagger identity set as in step 7, then `git push origin release-1.4.0` | `git ls-remote --tags` of each shows `release-1.4.0` and its `^{}` at the pushed commit |
| 10 | **The build check** | In the package check clone: Section 3's check (snapshot and restore of `%APPDATA%\jamovi`, then the build, the comparison, `main`'s reinstall and the restore) | the build-stamp classes only, as in R9a's Part 4 |
| 11 | **The GitHub Release** on the package repository | Web: Releases, Draft a new release, tag `release-1.4.0`, title "raidermetrics 1.4.0", NEW TEXT 4, the two `.jmo` files attached (D-12). (`gh release create release-1.4.0 --repo DJLacombeTTU/raidermetrics --title "raidermetrics 1.4.0" --notes-file <file> <jmo files>`) | each asset's SHA-256, downloaded again, equals the notes' |
| 12 | **The settings** | Web, in each repository's About box and Settings: description and topics (NEW TEXT 3); Issues on in the package repository and off in the validation repository (D-14); Wiki and Projects off. In the validation repository, `.github/README.md` per D-5. (`gh repo edit ... --description ... --add-topic ... --enable-issues=...`) | the front pages read as Section 5 drafts |
| 13 | **Make both public** | Web: Settings, Danger Zone, Change visibility, Public. (`gh repo edit ... --visibility public --accept-visibility-change-consequences`) | an anonymous request (`curl -s -o NUL -w "%{http_code}" https://api.github.com/repos/DJLacombeTTU/raidermetrics`) gives 200 for both public repositories and 404 for `raidermetrics-dev` |
| 14 | **Record** R9b in this plan (Section 9, a new subsection), and in CLAUDE.md (`origin`, and "Releasing a version", step 4, per D-13); commit on `dev-1.4`, and push on the owner's word | | |

**The owner's word is needed at steps 1, 3, 8, 11 and 13** at least. Each one changes something on GitHub that others can see, or that is hard to undo.

---

## 7. The open R9 items from 1.0.0

1. **The syntax round trip against the jmvcore that `install.packages()` gives a student today:** **done in R9a,** and it passed. On 2026-12-05 CRAN gave jmvcore 28.3, with R6 2.6.1, rlang 1.3.0, jsonlite 2.0.0 and base64enc 0.1-6. All 72 settings ran, all 1,433 tables matched, and the largest relative difference was 0 (Section 9.4).
2. **The no-reply address:** at R9b.
3. **The privacy items:** R9a's scans (Section 9.2). One finding, D-1.
4. **The README's public sections** (`RELEASE_1_0_PLAN.md` Section 3, item 3): proposals only, NEW TEXT 5. They go in the release D-8 settles. The table of contents asked for there exists since 1.0.0 ("## Contents").
5. **The ribbon icon:** **no documented route was found.**
   - **dev.jamovi.org** says nothing about module or menu icons. Read on 2026-12-05: "Distributing Modules" (tuts0111), the submission page, the module and analysis definitions, the index, project structure, the three UI design pages, "Getting Started" (tuts0101) and "Additional Notes" (tuts0112). The only related content is the analysis definition's `menuGroup`, "the name of the top level menu where the analysis should appear".
   - **The installed compiler** (jmvtools' jamovi-compiler 0.3.5) has no icon key in its analysis or module schemas. Its only `icons` property (`IconSupport` in `uictrlschemas.yaml`) belongs to options-panel controls.
   - So the route is a question for the jamovi team at R10. The SVG goes with the submission, as planned.
6. **For the submission comments at R10:**
   - O2's `minApp` question: dev.jamovi.org's pages do not mention `minApp`, or which series the library builds for.
   - The submission form asks for "the URL of your module's GitHub repository" and an optional subdirectory. It names no branch, tag or commit.
   - "Updates are typically pushed once a week (i.e. Mondays)."

---

## 8. Decisions for the owner

| ID | Question | Options | Recommendation |
|---|---|---|---|
| **D-1** | **The Windows user name in 23 committed Stata logs.** The 2026-11-12 cleaning covered 1.0.0's files. The logs written since by pipelines 75 to 100 (`validation/output/75_*.log` to `100_*.log`; list in Section 9.2) hold `C:/Users/<user>/...` in their `log:` header, the ado-path listing and the `which` lines: 67 occurrences. Only their writers and two specifications name them, and no hash list covers them. Every future Stata log will hold it again | (a) Clean them in `raidermetrics-dev` before R9b, as on 2026-11-12 (the path lines only, replaced by `%USERPROFILE%`, every other byte kept), in a commit to `validation/output/` on `dev-1.4`. The public 1.4.0 validation tree is then the tag's tree except those 23 files, whose only differing lines are path lines. Add to CONVENTIONS 7 a rule that a committed Stata log has its home path replaced, and keep the publishing scan as the stop. (b) Clean them in the next release, and publish the validation repository only then (the package repository can go first: it holds no logs). (c) Publish as they are | **(a).** It carries out the owner's 2026-11-12 decision (no user name in the public repository). The logs are outputs, not references, and CONVENTIONS 7 already compares their path lines by value in reruns. The rule keeps it from recurring |
| **D-2** | `tests/` in the package repository | (a) Left out; they live and run in the validation repository. (b) Included as they are: they stop while loading without `validation/` and `haven`. (c) A self-contained subset that skips without `validation/`: a `tests/` change in a later release, with its gate | **(a)** (Section 2.1) |
| **D-3** | `.claude/` in the validation repository | (a) Included: the hook that enforced hard rule 1, part of the record. (b) Left out as tool configuration | **(a)** (Section 2.2) |
| **D-4** | REVIEWERS.md in the package repository | (a) Not there; it is in the validation repository, and the submission comments and the package README link to it. (b) In both | **(a).** It follows decision 2's "the package files only"; its file names point into the validation repository |
| **D-5** | The validation repository's front page | (a) A `.github/README.md` (NEW TEXT 2), committed in `raidermetrics-dev`. GitHub shows it before the root README, and it never ships. (b) The root README only (the package's), with the About box saying what the repository is | **(a)** (Section 5) |
| **D-6** | The fix for the README's 104 relative links | (a) Absolute links to `raidermetrics-validation` at the release tag, written by a script at release step 1. (b) Links to its default branch. (c) Plain names | **(a)** (Section 4) |
| **D-7** | The package repository's front page until the README changes | (a) The 1.4.0 README as it is, with the description, the About box and the Release notes pointing to the validation repository (NEW TEXT 3 and 4). (b) Hold R9b until a README release | **(a).** The stale sentences are harmless (Section 5) |
| **D-8** | The version that carries the shipped-text changes: README links, public sections, the Releases page, the stale sentences. NEWS needs none | (a) A 1.4.1 documentation release soon after R9b, with a gate in 1.2.1's form (about 10 to 12 h). (b) The manual's release, with the short README (NEW TEXT 1), the links and the public sections together. (c) The next feature release | **(b).** One gate covers all the text changes. The README is about to be shortened anyway, and 11 KiB under GitHub's truncation limit |
| **D-9** | The license file in each repository | (a) The same GPL-2 `LICENSE` in both; the validation front page states the license (NEW TEXT 2). `.Rbuildignore`'s exclusion of `LICENSE` from `R CMD build` stays (DESCRIPTION's standard license needs no file). (b) `LICENSE` in the package repository only | **(a)** |
| **D-10** | Create the public repositories private first, verify, then make them public | (a) Private first; push, check clones, build check and settings, then public (step 13). (b) Public from creation | **(a).** Nothing is public until every check of Section 6 has passed |
| **D-11** | The GitHub CLI | (a) The owner installs it (for example `winget install GitHub.cli`) and runs `gh auth login`, so that R9b's GitHub steps are commands with checks. (b) The web interface for the rename, creation, Release, settings and visibility; `git` for the pushes, through Git Credential Manager | **(b).** The steps are few, and no new software is needed. (a) is equally sound if the owner prefers commands |
| **D-12** | The Release's `.jmo` files | (a) Release step 3's 2.7.41 build (`raidermetrics_1.4.0.jmo`, SHA-256 `91A2B8FE…`) and the 1.4.0 gate's 28.14 build, renamed with their series. The public clone's build is compared with them (step 10). (b) Fresh builds from the public clone in both series | **(a).** They are the builds the release step and the gate checked |
| **D-13** | Where the refresh goes in "Releasing a version" | (a) A new step 4, "Publishing", after step 3's push, on the owner's word (Section 3). (b) Inside step 3 | **(a)** |
| **D-14** | Issues | (a) On in the package repository; off in the validation repository, whose front page points to the package's tracker. (b) On in both | **(a).** One place for reports |
| **D-15** | R9a's scan and check tools (`scan.py`, `blobcheck.py`, `show.py`, `peek.py`, the round-trip driver; in `jamovi_dev\r9_work\`) | (a) Kept outside the repository for now, like R0's `privacy_scan.py`, and proposed for the repository in the manual's release. (b) Committed now under `validation/`: a `validation/` change, which this phase may not make | **(a)** |

*Settled (the owner, 2026-12-05 and 2026-12-06; recorded at R9b):* **D-1 to D-15 as recommended,** with these changes since:
- **The target is 1.4.1, not 1.4.0.** The copying audit of 2026-12-05 (`jamovi_dev\reports\2026-12-05_1134_R9-audit.md`) led to the patch release 1.4.1 (`PATCH_1_4_1_SPEC.md`), released on 2026-12-06 as `release-1.4.1` (`839aae7`). 1.4.0 is never published: the public repositories start at 1.4.1, and every `release-1.4.0` in Sections 2, 3, 5 and 6 reads `release-1.4.1` for R9b (QD-7).
- **D-1 (a) is done,** on `patch-1.4`: logs 87 and 89 were replaced in Q2 with the home path written `%USERPROFILE%`, the other 21 logs were cleaned in Q3, and CONVENTIONS 7 has the rule ("The home path in committed Stata logs"). The 1.4.1 tree holds the Windows user name 0 times; R9b checks that and changes no log.
- **D-5 (a):** `.github/README.md` holds NEW TEXT 2, then the owner's independence statement, then the trademark notice (Section 5, the note after NEW TEXT 2).
- **D-8 (b):** every change to README.md and NEWS.md waits for the manual's release; R9b changes neither.
- **D-12 (a), retargeted:** the Release's two files are release step 3's 2.7.41 build of 1.4.1 (`raidermetrics_1.4.1.jmo` from `main`'s build, SHA-256 `7EAE970D…`) and the 1.4.1 gate's 28.14 build (`gate_1_4_1_scratch\ui\`), renamed with their series.
- **NEW TEXT 4 is replaced** by the owner's Release notes (Section 5, the note after NEW TEXT 4).
- **D-10 (a), D-11 (b) and D-13 (a)** as recommended. D-13's step is "Releasing a version", step 4, in CLAUDE.md.

---

## 9. R9a results (2026-12-05)

All times are US Central, from the clock. R9a ran from 9:48 AM on `dev-1.4`, after `main`, in the main clone. Its work folder is `%USERPROFILE%\Desktop\jamovi_dev\r9_work\`, outside the repository; nothing from it was copied into the repository.

### 9.1 Preflight

The preflight passed at 9:48 AM:
- jamovi was closed;
- the only Claude Code process was this chat's; the other `claude.exe` processes are the Claude desktop app's;
- after `git fetch origin`, `main`, `dev-1.4`, `origin/main`, `origin/dev-1.4` and `release-1.4.0^{commit}` were all `c73d3e9a5fb2d9478f21c5ea80376d6ccc59b504`;
- the remote has the tag (`refs/tags/release-1.4.0` is `999a03ae…`, and its `^{}` is `c73d3e9…`);
- `dev-1.4` was checked out, with `git status` clean.

**GitHub, read-only:**
- `gh` is not installed;
- `git ls-remote` of `DJLacombeTTU/raidermetrics-dev` and of `DJLacombeTTU/raidermetrics-validation` both gave "Repository not found", as expected;
- `origin` is `https://github.com/DJLacombeTTU/raidermetrics.git`.

### 9.2 The snapshots and the scans

**The snapshots:** `git -c core.autocrlf=false archive release-1.4.0`, the package paths of Section 2.1, and the whole tree, into `r9_work\snap\`. They hold 142 and 1,248 files, and every blob id equals the tag's.

**The scan** (`r9_work\tools\scan.py`) reads every file, and inside every gzip (`.rds`), bzip2, xz and zip (`.omv`) file. It searches for:
- the Stata license values, read into variables from a kept batch log's banner and never printed: the serial number, the licensee and the organization as fixed strings, and the two banner lines whole;
- the Windows user name, the computer's name, and the personal address of the two early web commits, with its local part and mail provider;
- `C:\Users\` and `/c/Users/` paths, Unix home paths and OneDrive;
- e-mail addresses;
- `token`, `password` and `secret` as words, `ghp_`, `github_pat_`, `gho_`, AWS and Slack keys, `BEGIN … PRIVATE KEY`, and secret assignments;
- TTU R-numbers, SSN patterns, course codes, student identifiers, eRaider, `data-private` and a street address.

| Kind | Package tree | Validation tree |
|---|---|---|
| Files, and members scanned with the compressed contents | 142, 193 | 1,248, 1,520 |
| Stata serial number; banner lines | 0; 0 | 0; 0 |
| Licensee name (expected: the author) | 5 in README.md, `jamovi/0000.yaml` | 15 in CLAUDE.md, PILOT_SPEC.md, README.md, RELEASE_1_0_PLAN.md, REVIEWERS.md, `jamovi/0000.yaml` |
| Licensee organization (expected) | 3 in README.md, `jamovi/0000.yaml` | 6 in README.md, RELEASE_1_0_PLAN.md, REVIEWERS.md, `jamovi/0000.yaml` |
| Personal address, its local part, its provider | 0 | 0 |
| Computer name | 0 | 0 |
| **Windows user name** | 0 | **67 in 23 Stata logs (D-1)** |
| `C:\Users\` paths | 0 | 81: the same 23 logs (67), and 14 placeholders `<user>` or `...` in RELEASE_1_0_PLAN.md (12), ORDINAL_SPEC.md (1) and `.claude/hooks/protect-reference.sh` (1) |
| E-mail addresses | 4, all `donald.lacombe@ttu.edu` (DESCRIPTION, `0000.yaml`, README.md twice) | 26: the author's (10), `rwilliam@nd.edu` (9, gologit2's author, printed in Stata logs), `contact@jamovi.org` (3), `noreply@anthropic.com` (1), `noreply@github.com` (1), and 2 byte patterns inside two `.dta` files that are binary data, not addresses |
| Tokens, keys, secret assignments | 0 keys; "token" 2 (a `.gitignore` comment on httr's OAuth token, and `R/limreg_checks.R`'s "a token is not a number") | 0 keys; "token" 11, "password" 2, "secret" 4, `ghp_` 1: the package's 2, test descriptions of text tokens, and RELEASE_1_0_PLAN.md's own list of search terms |
| Course or student identifiers | 0 | 1: "PFP 6320" in CLAUDE.md, the course code, not a student identifier |
| R-numbers, SSN patterns, street address | 0 | 0 R-numbers or SSNs; "Lubbock" once, in RELEASE_1_0_PLAN.md's list of search terms |
| Unreadable compressed members | 0 | 0 |

**The 23 logs (D-1),** all in `validation/output/`, each with the user name twice unless noted:
- `75_stata_ols_terms.log`, `76_stata_binreg_terms.log`, `77_stata_ordreg_terms.log` (7), `78_stata_mnreg_terms.log`, `79_stata_fracreg_terms.log`, `80_stata_count_terms.log`, `81_stata_zi_terms.log`, `82_stata_limreg_terms.log`, `83_stata_intreg_terms.log`, `84_stata_panel_terms.log`, `85_stata_transform.log`;
- `87_stata_ols_diag.log`, `88_stata_limreg_diag.log` (6), `88d_stata_cm_boot.log`, `89_stata_binreg_diag.log`, `90_stata_panel_serial.log` (6), `91_stata_linktest.log`, `92_stata_plot_grids.log`, `93_stata_elasticities.log`;
- `95_stata_zi_infl_terms.log`, `96_stata_ordreg_vary_terms.log` (6), `97_stata_zi_score.log` (6);
- `100_stata_panel_predict.log`.

The scan reported only counts, file names and masked contexts. The 13 batch logs with a banner that remain in `jamovi_dev\scratch\` (dated 2026-10-29) are outside the repository; decision 3 leaves them.

### 9.3 Sizes

- **The package tree:** 3,582,030 bytes. Its largest files are README.md (500,800) and `R/intreg.h.R` (100,167).
- **The validation tree:** 648,336,528 bytes, about 121 MB as gzip.
- **The largest validation files:**
  - `validation/output/92c_compare_plot_grids.csv`, 45.1 MB;
  - `validation/output/78c_compare_mnreg_terms.csv`, 35.0 MB;
  - `validation/reference/stata_diag_grids.dta`, 31.0 MB;
  - `validation/output/26_mc_ordinal_npo_indicators.csv`, 27.5 MB.
- **Over 50 MB:** none in either tree.

### 9.4 The syntax round trip against today's jmvcore

**The library** (`r9_work\rt\lib_cran`), made by `Rscript --vanilla` with `.libPaths()` set to it alone, from 10:00:07 to 10:00:28 AM:
- `install.packages("jmvcore")` from CRAN's Windows binaries gave **jmvcore 28.3**, with R6 2.6.1, rlang 1.3.0, jsonlite 2.0.0 and base64enc 0.1-6;
- raidermetrics 1.4.0 was then installed from the package snapshot with `R CMD INSTALL`;
- the main library's jmvcore was 2.7.35 before and after.

**The run**, from 10:00:36 to 10:04:11 AM, used `tests/testthat/helper-syntax-roundtrip.R` from the validation snapshot, unchanged:
- **The reference:** computed as the suite computes it, in R 4.5.3 with jmvcore 2.7.35 (what jamovi 2.7.41 runs), with the package snapshot loaded by `pkgload::load_all()`. That is what jamovi's syntax mode shows the student.
- **The user's run:** each generated call evaluated in `Rscript --vanilla` with only the new library, on the CSV copies of the bundled data.

| Library of the user's run | jmvcore | Settings run | Tables compared | Largest relative difference | Checks (the test's, less the library build's) |
|---|---|---|---|---|---|
| Control: copied from jmvcore 2.7.35 and its closure, as the suite builds it | 2.7.35 | 72 of 72 | 1,433, all with the same names | 0 | 441, 0 failed |
| Today's CRAN | 28.3 (rlang 1.3.0 against the control's 1.1.7) | 72 of 72 | 1,433, all with the same names | 0 | 440, 0 failed |

stderr was empty, and both user runs wrote no log lines. In both, raidermetrics and jmvcore were loaded from the run's library, with `.libPaths()` equal to that library and R's own. The driver is `r9_work\rt\driver.R`, its output `driver_out.txt`.

### 9.5 The package snapshot builds the release's module

**The setup:**
- jamovi was closed;
- `%APPDATA%\jamovi` outside `modules` was snapshotted (1,579 files, 10:05:29 to 10:06:04 AM);
- the settings check passed (no `format` key at any level);
- `Built:` before was `R 4.5.0; ; 2026-12-05 14:55:57 UTC; windows` (release step 3's install).

**The build** ran in a copy of the package snapshot (`r9_work\p4\build\raidermetrics`), with `jmvtools::install(home = 'C:/Program Files/jamovi 2.7.41.0/bin')`, from 10:06:19 to 10:06:58 AM:
- it ended "Module installed successfully", with 94 output lines, read in full. The only warning was the known `DeprecationWarning: There is no current event loop`, and stderr was empty;
- `Built:` became `2026-12-05 16:06:30 UTC`;
- the regenerated `R/*.h.R` and `jamovi/0000.yaml` were identical to the snapshot;
- the build left `build/`, the `.jmo` and an empty `inst/i18n`, and no `temp/`.

**The comparison** (release step 3's comparison scripts, adapted) was with release step 3's `main` build (SHA-256 `91A2B8FE…`):
- **The entries:** 54, the same set **and the same order**.
- **Only 6 files differ:**
  - `jamovi.yaml` and `jamovi-full.yaml`: the `build-time` line only;
  - `DESCRIPTION`: the `Built:` line only;
  - `Meta/package.rds`: the `DESCRIPTION` Built field and the `Built` element's date only;
  - `R/raidermetrics.rdb` and `.rdx`: all 662 names match, and all 616 non-environment objects are identical. All 44 R6 generators are equal member by member, and so are the S3 methods table and the exports. `$lazydata` is empty in both. In `.__NAMESPACE__.` only `$path` differs (`.../r9_work/p4/build/raidermetrics/build/...` against `.../jamovi_dev/raidermetrics/build/...`).
- **No object differs,** and every other entry is byte-identical.
- **Hard rule 7:** `raidermetrics` is the only package under `R/`; there are 0 development-only names; `LICENSE` and `NEWS.md` are in the `.jmo`.

**The reinstall.** `main`'s own 2.7.41 build was installed again from the main clone (`jmvtools::install()`, 10:08:25 to 10:09:35 AM):
- the clone was at `c73d3e9`, with only R9a's uncommitted Markdown edits, which no build installs;
- the 15 `.jmo` files in the clone were copied aside first, each copy equal to its original;
- the output was as above, and `Built:` became `2026-12-05 16:08:47 UTC`;
- against release step 3's build, the 54 entries are the same set and order, and only the 4 build-stamp files differ: with the same build folder, `.rdb` and `.rdx` are byte-identical.

**The settings check** passed after the install.

**The restore** (10:10:15 to 10:10:19 AM) reported `"identical": true`: 1,579 files, 0 written, 0 removed. `modulesChanged` lists exactly those 4 build-stamp files. The settings check passed again, and `settings.json` is unchanged (`23A8F0A0…`).

### 9.6 The documentation carry-overs

**CLAUDE.md:**
- **"Version 1.1.0", the R9 open item:** a note of 2026-12-05 records decisions 2 and 3, the R9a/R9b split, and this plan.
- **"Version 1.3.0":** a note that items 3 to 5 of its order are replaced.
- **"Version 1.4.0":**
  - a pointer from M2's note to the new standing rule;
  - the new "The order of the work after 1.4.0" (decision 1).
- **"Releasing a version", step 2:** M2's ruling as a standing rule with its five conditions, "A stop raised by the gate's own tooling".

**`uitest/README.md`, step 3:** `npm ci --no-update-notifier`, matching CLAUDE.md.

### 9.7 R9b results (2026-12-06)

All times are US Central, from the clock. R9b ran from 11:23 AM in the main clone, on `dev-1.4`, with the owner present at each pause. It published **1.4.1** (Section 8, the settlement). Its work folders are `jamovi_dev\r9b_pub\` and `jamovi_dev\r9b_check\`, outside the repository. The owner's no-reply address is in R9b's report, not here.

**Done: steps 1 to 12 and 14. Deferred: step 13, and the install check from the public repository** (the owner, 2026-12-06, after step 12). Both public repositories stay private until the manual's release, because the README whose links resolve in them ships with that release (D-6, D-8). That release's Publishing step ("Releasing a version", step 4, in CLAUDE.md) adds its commit on top of 1.4.1's. The owner then makes both repositories public, and the deferred checks run: the anonymous API and front-page checks, each Release asset's SHA-256, and `remotes::install_github()` in a new library.

**The preflight** (11:23 AM) passed:
- `main`, `origin/main`, `patch-1.4` and `release-1.4.1^{commit}`, locally and on the remote, were `839aae7`, and `dev-1.4` = `origin/dev-1.4` = `0e1fa20`;
- the working tree was clean, jamovi was closed, and this was the only Claude Code session;
- `raidermetrics-dev` and `raidermetrics-validation` both gave "Repository not found".

**The address.** It has the form `<digits>+DJLacombeTTU@users.noreply.github.com`, and it differs from every address in R9a's scan and from every identity in this repository's history.

**The commit before publishing:** `e9d6e31`, on `dev-1.4`, pushed at 11:32 AM. It holds `.github/README.md`, CLAUDE.md's step 4 and the manual's decisions, and this plan's settlement.

**Steps 1 and 2, the rename** (PAUSE 1):
- The owner's first rename, reported at 11:34 AM, did not take: `raidermetrics-dev` gave 404 to authenticated requests while the old name answered. The owner renamed it again at 11:37 AM.
- `origin` was set to `https://github.com/DJLacombeTTU/raidermetrics-dev.git`. `git ls-remote origin` then listed 42 refs, byte-identical to the list saved before the rename; `main`, `dev-1.4`, `patch-1.4` and the 13 `release-*` tags equal the local refs.

**Step 3, the creation** (PAUSE 2, 11:41 AM): the owner created `raidermetrics` and `raidermetrics-validation`, private and empty. `git ls-remote` of each printed nothing and no error.

**Steps 4 and 5, the publishing clone and the trees:**
- **The clone:** `r9b_pub\pubclone`, at `release-1.4.1` (`839aae7`), clean.
- **The package tree:** `c1545f9d71bb85ce10cd3c6f2e71cf523135e588`. It has 142 files, all mode 100644 (`R/` 78, `jamovi/` 46, `data/` 10, and 8 at the top), 3,584,582 bytes. The paths are the same 142 as at 1.4.0. Within them 1.4.1 changed 7 files (`.Rbuildignore`, `DESCRIPTION`, `NEWS.md`, `README.md`, `R/binreg_diag.R`, `R/ols_diag.R`, `jamovi/0000.yaml`). Every blob is the tag's.
- **The validation tree:** `9042dc3134ec8fdd483c19684342743fe771d5d1`. It has 1,254 files, 648,802,232 bytes: the tag's 1,253 (1.4.0's 1,248 and 1.4.1's 5 new files) plus `.github/README.md` (blob `1a2dde30`), built with `git mktree`. `git diff-tree` against `release-1.4.1^{tree}` shows 1 added path and nothing else.
- **The snapshots,** unpacked with `git -c core.autocrlf=false archive`: 142 of 142 and 1,254 of 1,254 files with the tree's blob id, 0 mismatches.

**Step 6, the scans:**
- **The privacy scan** (R9a's `scan.py`, unchanged). In the package tree every category equals R9a's, file by file. In the validation tree:
  - **The Windows user name:** **0** (67 at 1.4.0).
  - **`C:\Users\` paths:** 16 (81 at 1.4.0): R9a's 14 placeholders and the 2 placeholders of CONVENTIONS 7's new rule.
  - **Unix home paths:** 0 (11).
  - **The Stata serial number and banner lines, the computer's name and the personal address:** 0.
  - **Every other category** (the author's name, organization and e-mail address, the 26 e-mail addresses, the search-term lists, "PFP 6320") equals R9a's.
- **The verbatim scan** (the audit's `verbatim_scan.py`, unchanged, against 11,709 Stata code and help files and the 37 manuals):
  - **The package tree:** 0 line runs, and 5 word runs, the GPL text in `LICENSE` and `README.md`.
  - **The validation tree:** 112 line runs and 11,549 word runs. Each Stata log's count equals the audit's.
  - **The audit's V1 (COUNT_SPEC.md) and V2 (MULTINOMIAL_SPEC.md) are gone.** The 2 new runs are bibliographic citations in `PATCH_1_4_1_INTERFACE.md` (D'Agostino, Belanger and D'Agostino 1990; Hosmer and Lemeshow 1980), the audit's "not findings" class.
  - The scanner found the user-written commands through a directory junction `r9b_pub\tools\stata_ado`, removed afterwards as a link only.

**Step 7, the commits** (11:46 AM): `git commit-tree`, the message "raidermetrics 1.4.1", author and committer Donald Lacombe with the no-reply address, no parent.
- **The package:** `ada05e55f4513b2403c3ab3ba94f49480987020c`.
- **The validation:** `8e9e913e95ceb1d05edf486ebb0d7334f39258d2`.
- **The commit objects' scan:** 0 for every private value; the author's name appears as author and committer.

**Step 8, the push** (PAUSE 3; 11:48 AM, on the owner's word): each commit to its repository's `main`. In fresh clones in `r9b_check\`, each repository has 1 commit, the no-reply identity, and 0 blob mismatches against `release-1.4.1` (142 of 142, 1,254 of 1,254); the only path not in the tag is `.github/README.md`.

**Step 9, the tags** (11:49 AM): annotated `release-1.4.1`, tagger the no-reply address, pushed.
- `raidermetrics`: `439215c7df9617c1147d393f97b917358ee9b762`, pointing to `ada05e55`.
- `raidermetrics-validation`: `56286b8b87c43aebb9a962e1bdd159c8ba7c9827`, pointing to `8e9e913e`.

**Step 10, the build check** (11:49 to 11:54 AM):
- **The setup:** jamovi was closed; `%APPDATA%\jamovi` was snapshotted (1,579 files); the settings check passed.
- **The build:** the package check clone's 2.7.41 build ran in 38.5 s. It ended "Module installed successfully" (94 lines, read in full, the known `DeprecationWarning` only, stderr empty), and `Built:` went from 16:20:14 to 17:50:52 UTC.
- **Against release step 3's `main` build** (`7EAE970D…`): 54 entries, the same set and order. 6 files differ, all build stamps (`build-time` twice, `Built:`, `Meta/package.rds`'s Built). In `.rdb` and `.rdx`, all 662 names match, the 616 other objects are identical, the 44 generators are equal, and only `.__NAMESPACE__.$path` differs. `NEWS.md` is identical; `raidermetrics` is the only package under `R/`; there are 0 development-only names and no `temp/`.
- **`main`'s own build was installed again** from the main clone, with `main` checked out and then `dev-1.4` again. Against release step 3's build, only the 4 stamp files differ. It stays installed (`Built:` 17:52:58 UTC).
- **The restore** reported `"identical": true` (0 written, 0 removed). The settings check passed after it; `settings.json` is unchanged (`23A8F0A0…`).

**Step 11, the Release** (PAUSE 4): the owner published "raidermetrics 1.4.1" on the package repository at the tag `release-1.4.1`, with the owner's notes (Section 5, the note after NEW TEXT 4) and two files:
- `raidermetrics_1.4.1_jamovi-2.7.41_windows.jmo`: release step 3's build, SHA-256 `7eae970de1194960ef8c6d040f0cc869bd3866a04644fa17b59e93d19b57cb03`;
- `raidermetrics_1.4.1_jamovi-28.14_windows.jmo`: the 1.4.1 gate's 28.14 build, SHA-256 `e48d2bdcc9bc924c6c190acdc43dfdfc01bd30975bed13a166d8ab8d0cde475a`.

The anonymous download check of the assets is deferred with step 13.

**Step 12, the settings** (the owner): both About boxes (NEW TEXT 3); Issues on in `raidermetrics` and off in `raidermetrics-validation`; Wikis and Projects off in both. The owner confirmed that the validation repository's front page is `.github/README.md`, and that its license link, `../LICENSE`, opens the GPL text.

**The refs at the end:**
- **`raidermetrics-dev`:** `main` = `release-1.4.1^{commit}` = `839aae7`; `dev-1.4` is R9b's Part 4 commit (R9b's report).
- **`raidermetrics`:** `main` = `ada05e55`; `release-1.4.1` = `439215c7` → `ada05e55`.
- **`raidermetrics-validation`:** `main` = `8e9e913e`; `release-1.4.1` = `56286b8b` → `8e9e913e`.
- An anonymous request gives 404 for all three: none is public.
