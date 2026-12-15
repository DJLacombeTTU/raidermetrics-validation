# MANUAL_SPEC.md: the raidermetrics Quick Start Guide and Reference Manual, and the release that ships them

**Status: released on 2026-12-15 as version 1.5.1 (`release-1.5.1`),** a patch release on `patch-1.5` (Section 35): its gate passed on the second run, on 2026-12-14 and 15 (Section 35.12), and release step 3 followed (Section 35.13). Publishing 1.5.1 (the two public repositories, the site with edition 1.5.1, and the Release with both documents' PDFs and both `.jmo` files, with Zenodo switched on by the owner first) and then R10 come next, on the owner's word. Version 1.5.0 was released on 2026-12-12 (`release-1.5.0`): its gate (D7) passed in one run on 2026-12-11 and 12 (Section 32), release step 3 followed (Section 33), and it was published (D8) on 2026-12-12, as recorded on `dev-1.5`.

The phases:

**D0, the plan, written 2026-12-06 on `dev-1.5` from `main` (`839aae7`).** It holds the tool check (Section 3), the chapter outline (Section 4), how the examples stay correct (Section 5), the README's rewrite (Section 6), the release that ships the manual (Section 7), the phases (Section 8), where the sources live (Section 9), and the decisions for the owner (Section 10). Its design sample was rendered outside the repository (Section 11). **No chapter is written; nothing in `R/`, `jamovi/`, `tests/`, `uitest/`, `validation/`, README.md, NEWS.md or `DESCRIPTION` changed.** The owner reviews the outline and the sample, and settles Section 10, before any chapter is written.

**D1, setup and probes, 2026-12-06.** The owner settled MD-1 to MD-21 as recommended on 2026-12-06, MD-8 after D1's probe, with the specifics, four design adjustments and the writing standard recorded in Section 10.1 and Section 12. D1 merged `dev-1.4` (MD-1), installed and pinned the tools, settled the PDF route, built the `manual/` skeleton, rebuilt the design sample, and probed `00refs.yaml` in both jamovi series (Section 13). Still no chapter is written, and nothing in `R/`, `jamovi/`, `tests/`, `uitest/`, `validation/`, README.md, NEWS.md or `DESCRIPTION` changed.

**D2, the screenshot run, 2026-12-06.** The math rendering test (the owner's condition on MD-21's option (a)), the screenshot driver `uitest/manual_shots.mjs`, the full shot list `manual/shots.yaml` (70 shots, its schema extended), and the 70 raw PNGs with their element boxes in `manual/images/raw/`, taken in jamovi 2.7.41 on the console (Section 14). Nothing else in `uitest/` changed, and nothing in `R/`, `jamovi/`, `tests/`, `validation/`, README.md, NEWS.md or `DESCRIPTION`.

**D3a, the first chapters, 2026-12-06.** The Preface and Chapters 1 to 5, the chapter pattern every analysis chapter follows (Section 16), the coverage of options, tables and plots with its generator (Section 17, the owner's addition of 2026-12-06), crops for the 18 shots these chapters use, the explanations of the message codes Chapters 4 and 5 list, and four additions to the retake list (Section 18). Nothing in `R/`, `jamovi/`, `tests/`, `uitest/`, `validation/`, README.md, NEWS.md or `DESCRIPTION` changed.

**D3a revision, 2026-12-06.** The owner's decisions on D3a (Section 10.4), with the new decision MD-22: **each analysis chapter is self-contained.** The chapter pattern was rewritten for it (Section 16), the shared options and tables are explained in each chapter from one catalog (`manual/options/shared.yaml`, `rm_shared()`), the Messages sections lead with each message's wording, coverage is counted per chapter (Section 17), Part III is redefined as optional depth (Sections 4.3 and 4.5), the PDF numbers figures by chapter and shows the Part titles, and Chapters 4 and 5 were revised to the new pattern (Section 18.7). Still nothing outside `manual/` and this file changed.

**D3b, Chapters 6 to 10, 2026-12-06.** Ordered, Multinomial, Fractional, Poisson and Negative Binomial Regression, each to the chapter pattern with its quick start; the shared catalog grown for what these analyses share (categories of the outcome, the link test, counts, exposure, zero inflation), with fragments; the explanations of every code the five chapters list; crops for 17 shots (the 16 the chapters use and `nbreg-score-test`); Chapter 25's five new quick starts; and fifteen rows and one caption fix on the retake list (Section 19). Still nothing outside `manual/` and this file changed.

**D3c, Chapters 11 to 14, 2026-12-06.** Tobit, Truncated, Interval and Panel Regression, each to the chapter pattern with its quick start, so that every analysis chapter is written; the shared catalog grown for the Tobit family (22 entries and 16 slots, used by all three chapters) without forking it; the explanations of every code the four chapters list, and five shared explanations extended for the new analyses; crops for the 13 shots the chapters use; Chapter 25 with all eleven quick starts; and nine rows on the retake list (Section 20). `options_map.R --check` passes for all eleven analyses. Still nothing outside `manual/` and this file changed.

**D3d, Parts III and IV and the appendices, 2026-12-07.** Chapters 15 to 22 (Part III, optional depth across the analyses), Chapter 23 (jamovi's formula syntax, written from jamovi's documentation, cited) and Chapter 24 (every message, generated), Appendices A to D and the License page, so that every chapter is written; the four open items for D3d (the outcome-transformation text in the shared catalog, the two empty explanations, the analysis chapters' references to Part III made links, and no numbered equation needed); crops for the 20 Part III and IV shots; seven retakes for legibility and a list of on-screen checks for the retake run (Section 15); and one explanation corrected (Section 21). Still nothing outside `manual/` and this file changed.

**D3e, the retake run, 2026-12-07.** In jamovi 2.7.41 on the console, with `main`'s 1.4.1 build: 42 shots taken (41 new, one retaken) for the pending calls, the legibility splits and `ordreg-marginal-results`; the panel halves of 13 splits re-cropped; `nbreg-score-test` dropped; the caption and alt fixes; every pending shot now in the chapters, with no wording changed; the eleven quick starts carried out in jamovi, all passing; and the on-screen checks of Section 15, three contradicted and one not checkable, moved to a list for D3g (Section 22). The driver gained a step that widens the results, the option guard before the panel is hidden, and a quick-start mode. Nothing in `R/`, `jamovi/`, `tests/`, `validation/`, README.md, NEWS.md or `DESCRIPTION` changed, and in `uitest/` only `manual_shots.mjs`.

**D5d, the raidermetrics Quick Start Guide, 2026-12-08.** The owner's decision MD-23: a short, reader-facing companion to the manual, written as its own document from the manual's sources (Section 10.12). A second Quarto profile of the same project renders it, web (under the site's `/quick/`) and PDF (`raidermetrics_quick_start_guide.pdf`), through the manual's tagged Typst route and the same build checks; passages both documents print come from one file (`manual/fragments/`, the quick starts, the "Which analysis?" table, Chapter 23, the messages catalog with a new `fix` field); the Preface and Chapter 25 name the guide. The screenshot audit of every image in both documents, the crops it allowed, the new shots for the guide and the clean mode of the screenshot driver for D6 are in Section 15; the result is Section 27. Nothing outside `manual/` and this file changed.

**D5c, the guide first; the Reference Manual for the details, 2026-12-08.** The owner's decision MD-24 (Section 10.13): the raidermetrics Quick Start Guide is the main document for users and the site's front door, and the long document, until now the user manual, is the raidermetrics Reference Manual, for readers who want the details. D5c served the guide at the site's root and the Reference Manual at `/reference/`, renamed the Reference Manual throughout, gave jamovi's References section two entries (the guide's first), and added the facts that left the README in D5b (Section 26.11): the limitations and what is out of scope, written once in `manual/limits.yaml` and printed in each analysis chapter, in Chapter 3 and on a new page of the guide; one sentence per Monte Carlo study in Appendix B; and a new Appendix E, "The bundled data sets". The result is Section 28.

**D5e and D5f, the guide's audit and its fixes, 2026-12-08.** D5e, an independent audit of the guide and of the Reference Manual's passages added since D3f, reported 56 findings; D5f verified each, fixed the documents, added one module message (`term_too_many`, for a term of more than two variables; MODULE_1_5_0_SPEC.md Section 1.6), and named every screenshot finding on the retake list (Section 15). The result is Section 29.

**D6, release step 1 of 1.5.0, 2026-12-08 and 09.** Version 1.5.0, NEWS, the builds; the clean mode of the screenshot driver built (Section 15) and every shot of both documents retaken in it with the 1.5.0 build, twelve of them at 1280 × 860 under the owner's rule (Section 15, item 7); the UI item files in 2.7.41 and the References items in 28.14; the documents rendered and checked; the full suite. The result is Section 30.

**D6b, the fix pass after D6, 2026-12-10.** Every analysis's weights box relabeled so that jamovi shows it whole, the guide's text decisions, D6's three text items, the References check fixed, the welcome-view guard, and 18 shots retaken; all eleven UI item files whole in 2.7.41, item D5 in both series, the documents and the full suite. The result is Section 31.

**D7, the gate, 2026-12-11 and 12.** Passed in one run from a fresh clone of `4f0f181`, in 11 h 59 min (Section 32).

**Release step 3, 2026-12-12.** The gate recorded, the documents' present-tense statements updated, `CITATION.cff`'s `date-released` set, `main` fast-forwarded and tagged `release-1.5.0`, and `main`'s 2.7.41 build installed (Section 33).

**Read with:**
- CLAUDE.md on `dev-1.4`: "The order of the work after 1.4.1" (the owner's manual decisions of 2026-11-26, recorded at R9b), "Stata in the public text", and "Releasing a version", step 4, "Publishing". *These are on `dev-1.4`, not yet on this branch* (MD-1). *Note (release step 3, 2026-12-12):* D1's merge (MD-1) brought them, and `PUBLIC_RELEASE_PLAN.md`, onto `dev-1.5`, and the release onto `main`.
- `PUBLIC_RELEASE_PLAN.md` on `dev-1.4`: Section 4 (the README's links), Section 5 (NEW TEXT 1 and 5), and D-6 to D-8.
- CONVENTIONS.md, README.md, NEWS.md, and each analysis's specification for its options and results.

| Decision | Subject | Recommendation |
|---|---|---|
| MD-1 | `dev-1.4`'s four documentation commits are not on `dev-1.5` | Merge `dev-1.4` into `dev-1.5` (an ordinary merge, the owner's approval) at the start of D1 |
| MD-2 | The Quarto version | Install the current stable Quarto (1.9 or later) at D1, pin it, and have the build check it |
| MD-3 | The PDF route to a tagged PDF | Typst, PDF/UA-1, checked by veraPDF; a probe at D1 settles book versus single document; LaTeX UA-2 the fallback |
| MD-4 | The sources folder | `manual/` |
| MD-5 | Where the sources are public | The validation repository (the whole tree); the rendered book on the package repository's Pages branch |
| MD-6 | The Pages build route | Rendered locally from the release tag at Publishing, committed to `gh-pages` with `git`, no Action |
| MD-7 | Editions on the site | The current edition at the site's root; each edition's PDF attached to its GitHub Release |
| MD-8 | `00refs.yaml` | Adopt it, after a probe in 2.7.41 and 28.14 at D1 |
| MD-9 | The version | 1.5.0 |
| MD-10 | The gate's form | 1.2.1's form, plus the manual's build checks in the gate's clone |
| MD-11 | The screenshot method | A driver beside the UI runner; raw PNGs and marker coordinates committed; markers overlaid as SVG at build time |
| MD-12 | The chapter order | Menu order for the analyses; a short "How every analysis works" chapter before them; the shared features after them |
| MD-13 | Zero inflation, and the Tobit family | Zero inflation in full in Poisson's chapter, Negative Binomial's chapter giving its differences; one chapter each for Tobit, Truncated and Interval |
| MD-14 | Where the README's long sections go | User sections into the manual; the Stata sections into the Stata appendix; the R-equivalent blocks into a new file in the validation repository |
| MD-15 | The DOI | The first DOI comes with 1.5.0's GitHub Release, after going public; 1.5.0's edition says where to find it, and the next release prints it |
| MD-16 | The R library that builds the book | A pinned library, as for validation |
| MD-17 | The typeface | Noto Sans (SIL Open Font License), served with the book and embedded in the PDF |
| MD-18 | Math and scripts on the web | Self-hosted; no request to a CDN |
| MD-19 | The messages catalog | Generated from the code, with hand-written explanations; the build fails when the two disagree |
| MD-20 | NEW TEXT 1's Stata wording | "Validated against Stata 19 and against independent R implementations" in place of "with Stata's conventions" |
| MD-21 | The sample's design details | As in the sample, or as the owner adjusts them (Section 11.3) |
| MD-22 | Self-contained analysis chapters | The owner's decision on D3a, 2026-12-06 (Section 10.4) |
| MD-23 | The raidermetrics Quick Start Guide | The owner's decision of 2026-12-08 (Section 10.12) |
| MD-24 | The guide first; the Reference Manual for the details | The owner's decision of 2026-12-08 (Section 10.13) |

*Status (D1, 2026-12-06):* all settled as recommended (Section 10.1). Done in D1: MD-1 (the merge), MD-2 (Quarto 1.11.9, pinned), MD-3 (the single-document Typst form, by the probe), MD-16 (the pinned R library), MD-17 and MD-21 (with the owner's four adjustments), MD-18 (no request to a CDN; the math method is for the owner, Section 13.9, DECISION NEEDED 2). **Open:** MD-8, with the probe's findings (Section 13.8). *Note (the owner, 2026-12-06, on D1):* MD-8 settled, adopted in D5; the math method settled as (a) on a condition (Section 10.2).

---

## 1. What the manual is

*Note (D5c, 2026-12-08; MD-24):* the document this section describes is the **raidermetrics Reference Manual**, for readers who want the details; until D5c it was called the user manual. The **raidermetrics Quick Start Guide** (Sections 4.6 and 10.12) is the main document for users, served at the site's root, with the Reference Manual at `/reference/`.

The raidermetrics Reference Manual is a Quarto book, published on the web and as a PDF, for anyone who downloads the module: how to install it, how each of the eleven analyses works, what every option and every table means, and how to read the results, with no exercises. Each chapter describes its method on its own terms. Stata is named in one appendix only, "Correspondence with Stata", which also carries the trademark notice and the independence statement. Every worked example runs on a data set bundled with the module, and every number in the text is computed by the package when the book is built, so the manual shows what jamovi shows. Each edition belongs to one module version and is rebuilt at each release. The text is licensed CC BY 4.0. The book is hosted on GitHub Pages from a branch of the public `raidermetrics` repository and linked from inside jamovi. Its screenshots come from jamovi 2.7 and are annotated with numbered markers and a matching list. Its design uses beta-hat blue `#3E6DA9` for text accents and headings, gold `#E6AC40` for accents only, sans-serif type, Quarto's default book layout and no dark mode, with the PDF matching the web. It has three callouts (Note, blue; Tip, gold; Warning, muted red), a student reference on jamovi's formula syntax, a "How to cite" page, and alt text throughout, with a tagged PDF.

## 2. The settled decisions

The owner settled these on 2026-11-26 (the formula-syntax section on 2026-11-25), and R9b recorded them in CLAUDE.md on `dev-1.4` (2026-12-06). This plan uses them and does not reopen them:
- **Audience:** anyone who downloads the `.jmo`; no exercises.
- **Form:** a Quarto book, web and PDF; worked examples computed by the package on the bundled data sets.
- **Editions:** each tied to a module version, rebuilt at each release.
- **Contents:** installation instructions; a "How to cite" page (CITATION.cff and a release DOI); a student reference section on jamovi's formula syntax for computed and transformed variables and filters; Stata named in one appendix only, "Correspondence with Stata", with the trademark notice.
- **Accessibility:** alt text, and a tagged PDF.
- **License:** the text under CC BY 4.0.
- **Hosting:** GitHub Pages, from a branch of the public `raidermetrics` repository, with a link from inside jamovi (`00refs.yaml`).
- **Screenshots:** jamovi 2.7 only, annotated with numbered markers and a matching list.
- **Style:** beta-hat blue `#3E6DA9` for text and headings, gold `#E6AC40` for accents only; Quarto's default book layout, sans-serif, no dark mode, the PDF matching the web; Note (blue), Tip (gold) and Warning (muted red) callouts.
- **The README** becomes short once the manual exists (NEW TEXT 1 is its draft), and every change to README.md and NEWS.md waits for the manual's release (D-8 (b)).
- **The library submission (R10)** waits until the manual is live.
- **Stata in the public text** (R9b's decisions 3 and 4): the independence statement and the trademark notice, word for word as CLAUDE.md records them; Stata described factually, never with its logo or in wording that suggests certification.

**Not recorded in any repository file:** the D0 prompt says the messages catalog is "generated from the code, as decided". No specification, plan or report records that decision (searched 2026-12-06: the repository's Markdown files and `jamovi_dev\reports\`, where the only "catalog" is R0-D9's "no translation catalog"). MD-19 asks the owner to confirm it, so that it is recorded.

## 3. The tools (D0, Part 1; read-only, 2026-12-06)

### 3.1 Quarto

- **Installed:** Quarto **1.8.27**, per-user, at `%USERPROFILE%\AppData\Local\Programs\Quarto` (on PATH). `quarto check`: Pandoc 3.6.3, Dart Sass 1.87.0, Deno 2.3.1, **Typst 0.13.0** (bundled); R 4.5.3 with knitr 1.51 and rmarkdown 2.30; Chrome headless found; TinyTeX not installed; "Tex: (not detected)", although MiKTeX's `pdflatex`, `lualatex` and `xelatex` are on PATH.
- **Current releases** (quarto.org, read 2026-12-06): 1.9 (released 2026-03-24; 1.9.38 on 2026-05-25), 1.10 (1.10.20 on 2026-10-30) and 1.11 (2026-11-02, from Posit's blog index; the download page did not render its version field). The exact current version is read again at D1.
- **What 1.8.27 lacks, which the manual needs** (Quarto 1.9 changelog and release post):
  - **Typst book projects** (the bundled `orange-book` extension, #13954). 1.8 renders a book to HTML only, or a single document to Typst.
  - **`pdf-standard`** (PDF/A and PDF/UA, experimental) for Typst and LaTeX, with `quarto install verapdf` to validate.
  - **Alt text passed to Typst's `image()`.** In the D0 sample, 1.8.27 wrote no alt text into the Typst source (0 `alt:` arguments).
  - **Typst 0.14.2,** whose PDFs are tagged by default. 1.8.27's Typst 0.13 writes untagged PDFs: the sample's PDF has no `/StructTreeRoot` and no `/MarkInfo` (it does have `/Lang`).
- **The install route** (the owner's approval needed, MD-2): the Windows installer or zip from quarto.org/docs/download, per-user like 1.8.27, or `winget install Posit.Quarto`. veraPDF then installs with `quarto install verapdf` (it needs Java, which Quarto's installer of veraPDF provides or asks for: to be confirmed at D1).
- *Note (D1, 2026-12-06):* D1 installed Quarto 1.11.9 and a Java runtime, and veraPDF needs Java on the path (Quarto does not provide it); Section 13.2.

### 3.2 The PDF route to a tagged, accessible PDF

| Route | What it needs | Tagged today? | Matches the web design? |
|---|---|---|---|
| **(a) Typst, `pdf-standard: ua-1`** (Quarto ≥ 1.9) | Quarto ≥ 1.9 (Typst 0.14.2 bundled), veraPDF | **Yes for a document;** Typst refuses to write a PDF that breaks UA-1. **Quarto's post of 2026-03-05: "Typst books are not yet compliant"**, from "a structural problem with the Typst orange-book package". No later fix was found in the 1.9 changelog; 1.10 and 1.11 were not read | Yes: the D0 sample matched it with a brand file, a 15-line header and the same font files |
| (b) Typst, untagged | Quarto 1.8.27 as installed | No | Yes (the D0 sample) |
| (c) LuaLaTeX, `pdf-standard: ua-2` (Quarto ≥ 1.9) | MiKTeX packages not installed: `tagpdf`, `latex-lab`, `pdfmanagement-testphase`, `unicode-math`. MiKTeX's kernel is LaTeX2e 2025-11-01. **MiKTeX's AutoInstall is on (`[MPM]AutoInstall=1`):** a LaTeX render installs missing packages silently, so D0 rendered no LaTeX | Quarto: "LaTeX supports the newer UA-2 standard"; LaTeX does not validate while it writes, and margin content prevents UA-2 | Harder: a separate template (KOMA `scrbook`) restyled to the web design |

**Recommendation (MD-3): (a).** It gives tagged output today, validates as it writes, and the sample shows it matches the web. Because of the orange-book defect, D1 probes both forms of (a) with the installed Quarto:
- **the book form**, Quarto's Typst book;
- **the single-document form**, the book's chapters included into one Typst document, as the D0 sample does (Section 11), with the chapter numbering and cross-references set by the manual's own Typst header.

The first that passes veraPDF's UA-1 check is used. If neither passes, (c) is the fallback, with the owner's approval to install its packages (with AutoInstall left on, the render itself installs them, so the approval comes before the first LaTeX render).

*Note (D1, 2026-12-06):* the probe settled it: the single-document form passes; the book form passes only with a table of contents limited to chapters (Section 13.3). No LaTeX was rendered.

### 3.3 Executing R in the book

- **The engine:** knitr, through Quarto's R support; `quarto check` finds R 4.5.3 and renders a knitr document.
- **The package:** each chapter's setup sources one helper file, which loads raidermetrics from the repository's own checkout with `pkgload::load_all(export_all = FALSE)`, so the book calls only the exported API, exactly as a user's R session does. It loads nothing from an installed copy, so an edition can only show the code of its own commit. The D0 sample did this from outside the repository, and `git status` stayed clean.
- **The data:** the bundled `.omv` files in `data/`, read with the base-R reader `uitest/read_omv.R` (base R and jsonlite), the reader the UI suite and the syntax round trip already use. D0 read `data/sim_binary.omv` and reproduced the README's numbers for Binary Regression exactly: N 2000, log likelihood −1136.152, x1 0.3398430 (SE 0.05170969).
- **The same functions jamovi runs:** the examples call the analysis functions (`raidermetrics::binreg()` and the others), whose results objects hold the same tables jamovi shows (`res$coefs$asDF`). The text formats each number as jamovi does by default (3 decimals, p as "< .001"), through one helper. *Note (D3a, 2026-12-06):* jamovi's default is not a fixed 3 decimals but, in each column, the decimals that give its smallest value three significant figures; the chapters use `jmv_col()` (Section 18.4).
- **Pinning an edition to a module version:**
  - the book's `_quarto.yml` names its edition (`1.5.0`), and the helper stops the build unless `packageVersion("raidermetrics")` equals it and jmvcore is 2.7.35 (the sample does both);
  - the colophon prints the version, the commit and the render date;
  - the edition is built from the release tag (Section 9).
- **Which R library:** the book needs knitr, rmarkdown, jsonlite and pkgload, all in the main R library today (knitr 1.51, rmarkdown 2.30, jsonlite 2.0.0, pkgload 1.5.3). MD-16 recommends a pinned library like the validation library, `manual/r_manual_packages.csv` with a setup script and `RM_MANUAL_LIB`, so that a gate's clone renders the same book. The validation library is not used: the book needs none of its packages.
- **A trap seen in D0:** `binreg()` stops with "argument "eventLevel" is missing, with no default" unless `eventLevel = NULL` is passed (the README already says hand-written calls pass it). Each example's R call is written as syntax mode generates it.

### 3.4 Screenshots

- **What the runner can do now:** `uitest/run.mjs` saves a screenshot of the jamovi window after every step (Playwright, through `lib/jamovi.mjs`), at jamovi's own size, 1280 × 800 in both series. `uitest/probe.mjs` runs one step file and saves a screenshot. Both set options and move variables through the panel exactly as a user does.
- **The plan for the screenshot run (MD-11):**
  - **A new driver, `uitest/manual_shots.mjs`,** beside the runner, reusing `lib/jamovi.mjs` (the launch, the pacing, the focus and session checks, the snapshot and restore of `%APPDATA%\jamovi`). It changes nothing in `run.mjs` or `lib/`, so the UI suite's own checks stay as they are.
  - **A shot list, `manual/shots.yaml`:** for each shot, the data set, the analysis, the steps (the item files' step vocabulary), the panel sections expanded, the scroll position, and the elements to mark, named by selector.
  - **Its output, committed:** the raw PNG of each shot (`manual/images/raw/<id>.png`), and a JSON file of each marked element's box, read from the page (`boundingBox()`), so a marker's position comes from jamovi, not from a hand-typed coordinate.
  - **The markers are drawn at build time,** as in the D0 sample: an SVG that embeds the untouched PNG and draws each numbered marker over it, and the matching list generated from the same table, so a number in the image and its line in the list cannot drift. The screenshot itself is never edited.
  - **Each shot's alt text** is written in `shots.yaml` beside it, and the build fails on a shot without one (Section 5).
  - **The run:** jamovi 2.7.41 only, on the console, the computer not used, the UI suite's session rules (CLAUDE.md, "UI suite"), default results settings (no `format` key), one session. Hashes of every PNG; duplicates fail the run, as for report screenshots.
- **Images in the PDF:** Typst 0.13 drew the sample's SVG, with its embedded PNG and markers, correctly (Section 11).
- *Note (D2, 2026-12-06):* the run went as planned, with these changes (Section 14.2):
  - the driver reads `shots.yaml` through R's yaml package, as `expected.R` reads the item files, since the UI suite has no YAML reader of its own;
  - it takes no snapshot of its own: the phase snapshots `%APPDATA%\jamovi` before the first launch and restores it at the end, and the driver empties jamovi's Recent list (`settings.json`, `backstage.recents`) before each launch, because the file menu lists files outside the bundled data sets;
  - each shot runs from a fresh launch, with the suite's session checks, pacing and option guard;
  - the PNGs are 1600 × 1000, the 1280 × 800 window at display scale 1.25, and the boxes are in the window's CSS pixels;
  - `shots.yaml` gained the fields `sections`, `scroll`, `keep_hover` and `error_expected`, and a selector vocabulary for the marked elements (`shots.schema.json`).

### 3.5 The release DOI

- **Zenodo's GitHub integration needs a public repository** (GitHub Docs, "Referencing and citing content": Zenodo can only access public repositories). Zenodo's help pages returned 404 on 2026-12-06, so its own wording was not read.
- **Each GitHub Release then gets its own DOI,** and the record has one concept DOI for all versions, the one to cite for the software in general.
- **The steps, at Publishing, after the owner makes the repositories public:**
  1. the owner signs in to Zenodo with GitHub and switches on `DJLacombeTTU/raidermetrics`;
  2. the next GitHub Release created after that is archived and given a DOI;
  3. the DOI and concept DOI are read from the Zenodo record.
- **What CITATION.cff must hold** (Citation File Format 1.2.0): `cff-version`, `message`, `title`, `authors` (family and given names, affiliation, ORCID if the owner has one), `version`, `date-released`, `license: GPL-2.0-or-later`, `repository-code`, `type: software`; after the first DOI, `doi` (the concept DOI) and `identifiers`. Zenodo reads CITATION.cff on a best-effort basis; a `.zenodo.json` would override it entirely, so the plan uses CITATION.cff alone. An invalid file can make Zenodo's archiving fail, so D5 validates it (`cffconvert --validate`, or the schema with Python's `jsonschema`).
- **The order problem (MD-15):** the first DOI can exist only after the repositories are public, which happens after the manual's release. So 1.5.0's edition and CITATION.cff cannot hold their own DOI.
- **Where CITATION.cff lives:** the package repository's root, where GitHub shows "Cite this repository" and Zenodo reads it. That adds it to the package tree's list in "Releasing a version", step 4 (a CLAUDE.md change for the owner), and to `.Rbuildignore` (`^CITATION\.cff$`), since `R CMD check` notes non-standard top-level files. The jamovi compiler copies it, but `R CMD INSTALL` does not install it, so it does not ship in the `.jmo` (hard rule 7).

### 3.6 GitHub Pages

quarto.org, "GitHub Pages" (read 2026-12-06), gives three routes: (1) render to `docs/` and commit it; (2) `quarto publish gh-pages`, which renders locally, copies the site to a `gh-pages` branch and pushes it; (3) a GitHub Action (`quarto-dev/quarto-actions/setup@v2` and `publish@v2`), which for R code needs `freeze: auto` with `_freeze/` committed, or the whole R environment rebuilt in CI.

**Recommendation (MD-6): render locally and commit with `git`.**
- **Why not as given:** the package repository holds no manual sources (they are in the validation repository, MD-5), so neither `quarto publish` from that repository nor an Action there can render the book.
- **The steps:**
  - at Publishing, the publishing clone renders the book from the release tag;
  - a check clone of the public package repository commits the rendered site to `gh-pages`, the first edition as that branch's root commit and each later edition on top of the last, never forced;
  - the owner sets Settings > Pages to "Deploy from a branch", `gh-pages`, `/` (root), once.
- **Why it fits:** nothing executes on GitHub, the site is exactly what the gate checked, and it follows Publishing's existing form (`git commit-tree`, one commit per release).
- **`.nojekyll`** at the site's root keeps GitHub from running Jekyll over it. `quarto publish` adds one; this route adds it too.
- **Pages from a private repository** needs a paid plan, so the site appears when the owner makes the repository public (R9b's step 13). Until then, the gate's checks run on the local render.

### 3.7 `00refs.yaml`

**The mechanism** (verified in the installed compiler, jamovi-compiler 0.3.5, and in jmv's own files):
- **The file:** `jamovi/00refs.yaml` holds one top-level `refs:` map of named entries (`type`, `author`, `year`, `title`, `publisher`, `url`; jmv's include `R` and `emmeans`).
- **Attaching an entry:** a results file names entries with `refs:` (a string or a list), either at its top level (`resultsschema.yaml`, line 19) or on an element (`resultelementschemas.yaml`).
- **What the compiler then writes:**
  - `R/00jmv.R`, a generated file holding the entries (`index.js`, lines 545 to 559; it deletes that file when `00refs.yaml` is absent);
  - a `refs=` argument in each `.h.R` where an element names one (`compiler.js`, line 368);
  - `refs.yaml` into the module itself (`index.js`, line 610).
- **What jamovi shows:** a References section under the analysis's results, which the user can show or hide from the ribbon's menu (jamovi forum, not verified in 2.7.41).

**Files it changes:** `jamovi/00refs.yaml` (new), the eleven `jamovi/*.r.yaml` (one `refs:` line each), and, generated by `jmvtools::prepare()`, `R/00jmv.R` (new) and the eleven `R/*.h.R`. That is code in `R/` and `jamovi/`, so the release that adopts it needs the full gate.

**Not verified in 2.7.41 or 28.14** (D1's probe):
- whether the References section shows by default;
- whether the entry's URL can be clicked;
- whether the new section changes any UI check, a saved file, or the syntax round trip;
- how a file saved under 1.4.x opens.

*Note (D1, 2026-12-06):* the probe answered the first three for the UI and for saved files, and the reverse question, how a file saved with the references opens in 1.4.1 (Section 13.8). The syntax round trip was not run. A top-level `refs:` in a results file changes no analysis's results frame: jamovi lists the entry in one References section at the end of the whole results panel.

**Versioning (MD-9):** each analysis's results gain an element, so by CLAUDE.md's rule ("an analysis's version is the module version in which its options or results last changed") all eleven become the new version. With new user-visible output in every analysis, the release is a minor version: **1.5.0**. Without `00refs.yaml`, the release changes only shipped text (README.md, NEWS.md; CITATION.cff does not ship), as 1.2.1 did, and would be 1.4.2.

---

## 4. The chapter outline

**The book's structure** (MD-12 for the order). Each analysis chapter has the same sections:
1. **What the model is and when to use it;**
2. **Its assumptions;**
3. **The options panel,** section by section, with one annotated screenshot of the whole panel and one per section that needs it;
4. **The results:** every table and plot, how to read it, and its footnotes;
5. **A worked example** on a bundled data set, every number computed at build time;
6. **Messages:** the Notices and rejections that analysis can give, in plain words, linking to the catalog.

**The counts behind the outline** (2026-12-06, from the YAML): 11 analyses; 629 options; 219 tables and 27 plots; 77 rejection codes and 116 note codes raised by the estimators (`rm_reject()`, `rm_note()`), with more raised by the jamovi layer itself; 10 bundled data sets.

### 4.1 Front matter and Part I, Getting started

| Chapter | Sections | Data and model of its example | Screenshots |
|---|---|---|---|
| Preface: about this edition | the module version and commit, jmvcore 2.7.35, the jamovi versions tested; how to read the book; the callouts | none | 0 |
| 1. Installing raidermetrics | requirements (jamovi 2.7.41 or later in the solid series); from the jamovi library (once listed: kept as the README's placeholder until R10); side-loading a `.jmo` from the Releases page, one file per jamovi series; the Econometrics menu; updating and removing; installing the R package | none | 4: Modules > jamovi library; the Sideload tab; the Econometrics menu; the module listed as installed |
| 2. A first analysis | opening a bundled data set from the Data Library; data types and measure types (Nominal, Ordinal, Continuous) and why they matter; running Linear Regression; reading a table and its footnotes; saving and reopening a `.omv`; copying results | Simulated OLS data: `y` on `x1`, `x2`, `f1` | 4: the Data Library's raidermetrics folder; the spreadsheet with the variable types; the first analysis; a footnote and a Notice |
| 3. How every analysis works | the variable boxes; the Model section (main effects in place); standard errors (model-based, robust, clustered) in one paragraph each, with the full treatment in Chapter 17; probability weights; missing values and listwise deletion; factors and treatment contrasts; Notices versus rejections; results that blank instead of failing | Simulated OLS data | 2: the panel's anatomy, labeled; the results' anatomy |

### 4.2 Part II, The analyses (menu order)

| Chapter | Panel sections beyond the common ones | Data and model of its example | Screenshots |
|---|---|---|---|
| 4. Linear Regression (Robust SE) | Marginal Effects, Diagnostics, Tests, Plots, Save | Simulated OLS data: `y` on `x1`, `x2`, `f1`, the default HC1, then clustered by `cluster_id`, then weighted by `w` | 4: panel; results; Diagnostics with the residual and Q-Q plots; the clustered footnote |
| 5. Binary Regression (Logit/Probit) | Event level, link, Classification, the ROC curve | Simulated binary data: `ybin_f` on `x1`, `x2`, `f1`, logit; probit for comparison | 4: panel; results with odds ratios; classification; ROC curve |
| 6. Ordered Regression (Logit/Probit) | Proportional Odds (the Brant test, the generalized model, Vary across thresholds) | Simulated ordinal data: `y_ord_f` on `x1`, `x2`, `f1`, logit with odds ratios, predictive margins and the Brant test; probit for comparison. *As built (D3b):* the model with `x2` varying across thresholds has no committed reference on the bundled data, so it is explained with its shot but is not a worked example (Section 19.4) | 4: panel; results with thresholds; the Vary box; the Brant test. *D3b:* plus `ordreg-marginal` and `ordreg-margins-plot` to come |
| 7. Multinomial Regression (Logit/Probit) | the base outcome; tests across outcomes; combining outcomes | Simulated multinomial data: `mode` on `x1`, `x2`, `f1`, logit, base Car, with relative risk ratios, predictive margins and the tests for combining outcomes | 3: panel; coefficients by outcome; marginal effects on every outcome. *D3b:* plus `mnreg-marginal` and `mnreg-margins-plot` to come |
| 8. Fractional Regression (Logit/Probit) | the outcome summary; robust SEs by default | Simulated stock shares: `stock_share` on `x1`, `x2`, `f1`, logit with robust SEs, odds ratios and predictive margins; probit for comparison | 3: panel; outcome summary and coefficients; margins plot. *D3b:* plus `fracreg-marginal` to come; `fracreg-results` to retake |
| 9. Poisson Regression | exposure and offset; Goodness of Fit; Zero Inflation (the inflation equation and its terms); the observed and predicted counts | Simulated late payments: `late_payments` on `x1`, `x2`, `f1` with exposure `months_observed`, robust SEs, the frequency table; then `late_payments_zi` with zero inflation on `x2` and `f1` | 4: panel; results with incidence-rate ratios; the Zero Inflation section; the counts plot. *D3b:* plus `poissonreg-marginal` and `poissonreg-margins-plot` to come; `poissonreg-zi` to retake as two shots |
| 10. Negative Binomial Regression | Dispersion; the overdispersion test; the score test for zero inflation; zero inflation, in full (MD-13 as amended by MD-22) | Simulated late payments: the same model, model-based SEs, with the score test on `x1`, `x2`, `w` and `f1`; the same score test for `late_payments_zi`; the zero-inflated model of `late_payments_zi` on `x2` and `f1` | 3: panel; dispersion and the overdispersion test; the score test. *D3b:* the score test as `nbreg-ziscore`, with the example's predictors (it replaces `nbreg-score-test`), plus `nbreg-zi`, `nbreg-marginal`, `nbreg-margins-plot` and `nbreg-counts-plot`, all to come |
| 11. Tobit Regression | the limits; the four kinds of marginal effects and their comparison; the heteroskedasticity and normality tests | Simulated 401(k) contributions: `contrib_pct` on `x1`, `x2`, `f1`, censored at 0 and 15. *As built (D3c):* model-based SEs, the four marginal effects averaged over the rows, the heteroskedasticity, normality and link tests; the margins plot of `x1` on the observed mean | 3: panel with the limits; censoring summary and coefficients; comparison of marginal effects. *D3c:* plus `tobitreg-marginal` and `tobitreg-margins-plot` to come |
| 12. Truncated Regression | the truncation point; the three kinds of marginal effects | Simulated advisory clients: `assets_k` on `x1`, `x2`, `f1`, truncated below at 250. *As built (D3c):* model-based SEs, the three marginal effects, the predictive margins and the link test; the margins plot of `x1` on the mean in the truncated population | 2: panel; results. *D3c:* plus `truncatedreg-marginal` and `truncatedreg-margins-plot` to come |
| 13. Interval Regression | two bound variables, or bracket codes with cut points; the bound summary | Simulated 401(k) contributions: `contrib_lo` and `contrib_hi` on `x1`, `x2`, `f1`; then the same data as bracket codes. *As built (D3c):* the bounds with the four marginal effects at the limits 0 and 15 and the three diagnostics; the bracket codes as a computed variable `band` (the bundled data hold none; the formula of D2's shots), which gives the same intervals and estimates; the margins plot of `x1` on the observed mean | 4: panel with bounds; panel with brackets; the Brackets table; results. *D3c:* plus `intreg-marginal` and `intreg-margins-plot` to come |
| 14. Panel Regression | unit and time; the estimators (pooled, fixed effects, random effects with Mundlak, between, first differences); time effects; Specification Tests; variance components | Simulated household panel: `savings_pct` on `income_k`, `debt_ratio`, `educ_yrs`, `region`, `employment`, unit `household`, time `year`; fixed versus random effects; then the unbalanced panel. *As built (D3c):* fixed and random effects with cluster-robust SEs and the Hausman test (the robust form, the Mundlak test); fixed effects on the unbalanced panel; Wooldridge's test on `income_k` and `debt_ratio` alone, the model its reference covers (Section 20.4); the margins plot of `income_k` | 4: panel with unit and time; estimator choice; variance components and coefficients; specification tests. *D3c:* plus `panelreg-marginal` and `panelreg-margins-plot` to come; `panelreg-spec-tests` to retake as two shots |

*Note (D3a revision, 2026-12-06; MD-22):* every analysis chapter is self-contained (Section 16). Besides the shots in the table above, each analysis chapter shows **the Marginal Effects section** (id `<analysis>-marginal`) and **the Plots section with the margins plot**, each taken with the chapter's own model. Binary Regression uses `plots-margins`, Fractional Regression `fracreg-margins-plot`; the other nine margins-plot shots and all eleven Marginal Effects shots go on the retake list (Section 15). The panel sections listed above are the analysis's own; the shared ones (the variable boxes, the Model section, standard errors, the confidence interval, Marginal Effects, Tests, Plots, Save) are explained in full in every chapter as well.

### 4.3 Part III, Features every analysis shares

**Part III is optional depth across the analyses** (MD-22): the theory behind a feature, how to choose among its variants, how it differs from one analysis to another, and the Model Builder in depth. Nobody needs Part III to use an analysis: each analysis chapter explains every option, table and plot it has, the shared ones included, and a reference from it to Part III points to more depth, never to something the chapter leaves out.


| Chapter | Sections | Data and model of its example | Screenshots |
|---|---|---|---|
| 15. Interactions, squares, logs and IHS | the Model Builder in depth (an interaction, a square, removing a term, the order of terms); how the labels read; the square-after-a-product defect in jamovi's Model Builder and its workaround; choosing between a log and the IHS; outcomes with zeros or negative values (the README's section, rewritten); how terms enter each analysis, compared | Simulated OLS data: `x1 × f1`, `x2²`, IHS of `x1` (and the log's rejection, since `x1` has values at or below 0) | 4: building an interaction; a square; the Transformations list; the Units Check table |
| 16. Margins, marginal effects and elasticities | the theory of average effects, effects at the means and predictive margins, and when they differ; conditional effects and what their differences test, in linear and in nonlinear models; turning points and their intervals; percentage effects and elasticities; how each analysis's scale changes them | Simulated binary data, the Chapter 5 model with `x1 × x2` | 3: Marginal Effects section; conditional effects; elasticities |
| 17. Standard errors and weights | the theory of model-based, robust (HC1, HC3) and clustered standard errors; choosing among them; few clusters; probability weights and what they change; how the choices differ across the analyses | Simulated OLS data | 1: the SE choices with their footnotes |
| 18. Diagnostics | each test across the analyses (heteroskedasticity, VIF, RESET, normality, Hosmer–Lemeshow, the link test, ROC area); what a rejection means and what it does not; choosing among them; the Notices when a test cannot run | Simulated OLS data; Simulated binary data | 1: the Diagnostics section |
| 19. Plots | the margins plot and the effect plot across the analyses; pointwise bands; resizing; reading the plotted-values tables | Simulated binary data | 3: margins plot; effect plot; resizing a plot |
| 20. Saving values to the spreadsheet | the Save columns of every analysis, compared; rows outside the sample; using the saved columns | Simulated OLS data | 2: the Save section; the new columns in the spreadsheet |
| 21. Opening plotted values as data | the button; the new data set and its columns | Simulated binary data | 2: the button; the new window |
| 22. Syntax mode and running the analyses in R | turning syntax mode on; copying the call; installing the package; loading data with the right factor levels; the results as data frames; the estimators (`*_fit()`) and `positions`; how the R defaults compare (the README's "Relation to R defaults", in the manual's words) | Simulated binary data, the README's example | 2: syntax mode on; the call above the results |

*As built (D3d, 2026-12-07; Section 21):*
- **The examples** run on the bundled data, but no committed reference covers a model with terms on them (the terms references use the simulated terms data of script 74a). So the examples with a product, a square or a transformation (Chapters 15, 16 and 19) are checked against base R at build time (`lm.fit()` with the HC1 variance by hand; `glm()` at a tight tolerance with the conditional effects by their formula), and every main-effects example against the committed references (`r_ols_*`, `r_binreg_logit_*`, `r_binreg_probit_oim`, and the bundled-data blocks of `r_diag_ols`, `r_diag_binreg`, `r_diag_grids` and `r_diag_elas`).
- **Chapter 15** uses one model per term (the product, the square, the IHS of `x1`, the IHS outcome), the four of D2's shots, rather than one model with all three terms.
- **Chapter 16** adds the main-effects logit's conditional effects, whose change with `x2` comes from the logistic curve alone, beside the model with `x1` × `x2`.
- **Chapter 17** compares Linear Regression's four standard errors and Binary Regression's three; **Chapter 18** Linear and Binary Regression's tests; **Chapters 19 and 21** the margins plot of `x1`; **Chapter 20** Linear Regression's Save columns and `ols_fit()`; **Chapter 22** the README's example, from the CSV copy in `validation/data/`.
- **Chapter 22** takes over "Relation to R defaults" as five tables by topic (standard errors; probability weights; outcomes, factors and models; margins and terms; diagnostics and tests), without the README's numbers; the four comparisons that need only R itself run at build.

### 4.4 Part IV, Reference, and the appendices

| Chapter | Sections | Data and model of its example | Screenshots |
|---|---|---|---|
| 23. jamovi's formula syntax | computed variables (operators, conditions, logs and other transformations, standardizing); transformed variables; filters; row and V functions; worked recipes (log of income, a dummy, a percentile rank, years since 2019, a filter on years); common mistakes. **Written from jamovi's documentation (docs.jamovi.org: "Computed Variables", "Transformed Variables", "Filtering Data", "Row and V Functions", "List of Functions"), cited, in the manual's own words.** That documentation is under CC BY-SA 4.0 (its footer, read 2026-12-06); since nothing is copied, the manual's CC BY 4.0 is unaffected, and short attributed quotations stay within either license. Every function named is checked against jamovi 2.7.41 in the screenshot run | Simulated household panel; Simulated OLS data | 4: a computed variable; a transformed variable; a filter; the function list |
| 24. Messages | every Notice and rejection, grouped by analysis and topic, each with what it means and what to do; generated from the code (MD-19) | none | 0 |
| 25. Quick reference | the "Which analysis?" table, on one PDF page: each kind of outcome, the analysis for it and its chapter, the analyses' titles read from their `.a.yaml` and the chapter numbers from `_quarto.yml`; then every analysis's quick start, one PDF page each, the same text as at the top of its chapter (Section 16, "The quick start"), from `manual/quickstart.yaml`; and, while chapters are stubs, the list of the quick starts to come. Added on the D3a revision (the owner, 2026-12-06) | none | 0 |
| Appendix A. How to cite | the citation (APA and BibTeX), from CITATION.cff; the DOI (MD-15); citing the edition | none | 0 |
| Appendix B. How the results were checked | the decision rule; the independent R implementations; the Monte Carlo studies; the test suite and the click-through suite; where the evidence lives (the validation repository at each release's tag). **Without naming Stata:** it refers to Appendix C for the comparisons with a second statistical package | none | 0 |
| Appendix C. Correspondence with Stata | the independence statement (word for word); the Stata command behind each analysis; where raidermetrics follows Stata and where it differs; the comparisons with Stata 19; the trademark notice (word for word) | none | 0 |
| Appendix D. Changes by edition | each edition's module version and what changed in the manual | none | 0 |
| License | the text under CC BY 4.0; the module under GPL (>= 2); the fonts under the SIL Open Font License; jamovi's documentation, cited under CC BY-SA 4.0 | none | 0 |

*As built (D3d, 2026-12-07; Section 21):*
- **Chapter 23** was written from the five docs.jamovi.org pages (`data/data_2_computed_variables.html` to `data_6_filtering_data.html`, read 2026-12-07), which a read-only agent fetched and summarized as facts; the chapter cites them with their license. Its recipes (log of income, an indicator, years since 2019, centering, standardizing, a household mean, a percentile rank, two filters) are recomputed in R at build (`examples/formula.R`) for the statements the text makes about them. The documentation spells the missing-value function `IFMISSING`.
- **Chapter 24** is generated (`R/messages.R`, `rm_msg_listings()` and `rm_messages_catalog()`): it reads which analysis chapter lists each code, under which topic, from their `rm_messages()` calls; codes listed by two or more families of analyses are grouped by topic, the others by analysis or family, and the two that no chapter lists in a section of their own. Each entry shows the message in full, the code, and links to the analysis chapters' entries.
- **Appendix A** builds the citation from `DESCRIPTION` and `jamovi/0000.yaml` (`R/cite.R`), and reads `CITATION.cff` instead once it exists; the DOI is a visible placeholder.
- **Appendices B and C** read their counts from `validation/reference/SHA256SUMS`, `validation/output/*compare*.csv`, `validation/output/*indicators*.csv`, `tests/testthat/` and `uitest/clickthrough_*.yaml`; Appendix C reads the independence statement and the trademark notice from `.github/README.md` and checks them against CLAUDE.md.
- **Appendix C's ids** are `sec-correspondence` and `sec-corr-*`, not `sec-stata`, so that no source outside `c-stata.qmd` holds the word.
- **Appendix D** keeps a list of editions in the appendix itself, the current one taking its version from `rm-edition`.

*Note (D3a revision, 2026-12-06):* the owner added Chapter 25, Quick reference, to Part IV, and a quick start at the top of every analysis chapter (Section 16). Part IV's chapters keep their numbers, 23 and 24, since Chapter 25 comes after them. The quick starts of Linear and Binary Regression are written; the other nine are listed as to come.

### 4.5 The screenshot count

| Part | Screenshots (D0) | Planned (D3a revision) | Planned (D3b) | Planned (D3c) |
|---|---|---|---|---|
| Front matter and Part I | 10 | 10 | 10 | 10 |
| Part II (eleven analyses) | 38 | 58 | 60 | 60 |
| Part III | 18 | 18 | 18 | 18 |
| Part IV | 4 | 4 | 4 | 4 |
| **In all** | **70** | **90** | **92** | **92** |

*Note (D3a revision, 2026-12-06; MD-22):* Part II gains each analysis's Marginal Effects shot (11) and a margins-plot shot for the nine analyses that have none in their own model (Binary Regression's chapter uses `plots-margins`, Fractional Regression's `fracreg-margins-plot`). The retake rule for a table cut off by the window (Section 15) adds a second shot for each shot it splits, six so far (`ordreg-vary`, `poissonreg-panel`, `nbreg-panel`, `ols-diagnostics`, `ols-clustered`, `binreg-classification`), so after the retake run the count is expected to be 96, or more if D3b to D3d add to the list. The 70 taken in D2 are unchanged.

*Note (D3b, 2026-12-06):* Chapter 10 adds two shots of its own, `nbreg-zi` (its Zero Inflation section, since it explains zero inflation in full) and `nbreg-counts-plot`; `nbreg-ziscore` replaces `nbreg-score-test` one for one. `poissonreg-zi` is split into two by the legibility rule, so after the retake run the count is expected to be 99, or more if D3c and D3d add to the list.

*Note (D3c, 2026-12-06):* Chapters 11 to 14 add no shot beyond the plan: their eight new shots, a Marginal Effects shot and a margins-plot shot for each, were counted in the D3a revision's 58. `panelreg-spec-tests` is split into two by the legibility rule, so after the retake run the count is expected to be 100, or more if D3d adds to the list.

*Note (D3d, 2026-12-07):* Parts III and IV use the 20 shots D2 took for them, each cropped, with no shot pending, and add none. Seven are on the retake list for legibility, each as two shots (Section 15), so after the retake run the count is expected to be 107.

Each is one jamovi 2.7.41 window at 1280 × 800. Some chapters will crop a shot to a region (a panel section or a table) at build time, from the same raw PNG; a crop is not a new shot.

### 4.6 The raidermetrics Quick Start Guide (MD-23; D5d)

A second document of the same project (Section 10.12), in the owner's order. Its files are `index.quick.qmd` (the home page; a book's home must be a root `index.*` file) and `quick/01-installing.qmd` to `quick/19-cite.qmd`, listed in `_quarto-quick.yml`. Each chapter after the home page links to the manual's chapter ("*For more, see Chapter N of the manual.*"). The page counts as built are in Section 27.

| Guide | Item | Sources | Screenshots |
|---|---|---|---|
| What raidermetrics is (home page, unnumbered) | 1 | new text; each analysis's title and its own description (`description: main:` of its `.a.yaml`), read at build | none |
| 1. Installing raidermetrics | 2 | `fragments/install-*.qmd` (5, from Chapter 1); the menu paragraph new | `install-library`, `install-sideload`, `install-menu`, `install-installed` |
| 2. Your first analysis | 3 | `fragments/first-*.qmd` (9, from Chapter 2: the setup, opening, the data, the measure types, running, the Coefficients table with its reading and check, footnotes, saving) and `how-messages.qmd` (Chapter 3); one opening line and one line on the results new | `first-library`, `first-spreadsheet`, `first-analysis`, `first-footnote-notice` |
| 3. How every analysis works | 4 | `fragments/how-*.qmd` (6, from Chapter 3); the Model section and the standard errors' opening line new | `anatomy-panel` |
| 4. Which analysis? | 5 | `rm_quickref_which()` (Chapter 25's table, `quickstart.yaml`), with a column for the guide's page and one for the manual's chapter | none |
| 5 to 15. The eleven analyses | 6 | `rm_quickstart()` as in the chapters and Chapter 25 (at 8.5 pt in the PDF, so that it fits under the chapter's heading; Chapter 25 sets it at 9 pt under a smaller one), then "In jamovi" (unnumbered) on the next PDF page: the panel and the results, side by side on the web and one above the other in the PDF (`rm_guide_analysis()`, `quick/guide.yaml`), the results' caption naming the marker of the table to read first, computed from `quickstart.yaml`'s `read_first` and `shots.yaml`'s markers | see "Shots for the Quick Start Guide" (Section 15): 13 existing, 9 for D6 |
| 16. Common tasks | 7 | seven sections, about one PDF page each (no forced page break: a task that ran a few lines over its page cost a page); the how-to lines new, every label and section of the panel read from the module's YAML; `fragments/how-se-change.qmd`, `how-weights.qmd`, `how-weights-jamovi.qmd` (Chapter 3), `terms-interaction-howto.qmd`, `terms-square-howto.qmd`, `terms-power-box.qmd` (Chapter 15), `plots-margins-intro.qmd`, `plots-margins-reading.qmd` (Chapter 19), `saving-intro.qmd`, `saving-columns.qmd` (Chapter 20), `syntax-mode-on.qmd`, `syntax-mode-copy.qmd` (Chapter 22) | `binreg-marginal`, `terms-interaction`, `ols-clustered`, `ols-panel`, `plots-margins`, `save-section`, `save-columns`, `syntax-menu`, `syntax-call` |
| 17. jamovi's formula syntax | 8 | `chapters/23-formula-syntax.qmd`, included whole; a closing line links to it in the manual | `formula-compute`, `formula-transform`, `formula-filter`, `formula-functions` |
| 18. When something goes wrong | 9 | `rm_guide_problems()`: 13 messages from `quick/guide.yaml`, each with its wording as the analysis chapters show it (`rm_message_shown()`), whether it stops the analysis, the new `fix` of `explanations.yaml`, and a link to its entry in the manual's Chapter 24 | none |
| How to cite, and the license (unnumbered) | 10 | `fragments/cite-*.qmd` (4, from Appendix A) and `license-body.qmd` (the License page without its trademark paragraph) | none |

**References.** The guide's references to its own sections are cross-references; a reference to a section of the manual (from the quick starts, the fragments, Chapter 23 or the guide's own text) becomes a link to the manual's site, "Section 4.3.4 of the manual", through `filters/manual-links.lua` and the list `R/guide.R` writes from the rendered manual (`_guide_links.json`), so its number is the manual's own. The fragments' references name sections the guide also has, under the same ids (`sec-install-*`, `sec-first-*`, `sec-how-*`), so they stay inside the guide.

---

## 5. How the examples stay correct

1. **Every number in the text is computed at build time.** No number is typed: the text cites R values inline (`` `r num(x1$est)` ``), and the tables come from the results objects. The D0 sample does both.
2. **The build fails on any error.** Each chapter runs with `error: false`, so an R error stops the render. Each worked example ends with a check chunk (`stopifnot()`) on its key numbers, so a change in the package that moves a number stops the build until the text is reread. The sample's check names the values the README and the test suite record for its model.
3. **Every example call also runs in the test suite.** Each example's call is written once, in `manual/examples/<chapter>.R`, which the chapter sources. A new test file, `tests/testthat/test-manual-examples.R`, sources the same files, runs each call through the suite's own helpers (`helper-syntax-roundtrip.R`'s comparison, a fresh R session with only raidermetrics and its dependencies), and checks each table equals the module's own. A change that breaks an example then fails the suite, which runs at every phase and gate, not only when the book renders. That is a `tests/` change, in the manual's release (Section 7), with standing rule 10's coverage.
4. **The screenshots match the version.** The shot list records the module version it was taken with. The build stops if that differs from the edition's, so a release that changes a panel retakes its shots.
5. **The build's other checks** (Section 8, D5):
   - every image has alt text;
   - no link is broken, internal or external;
   - the PDF passes veraPDF's UA-1 check (or UA-2, under the LaTeX route);
   - the HTML has no axe accessibility violation (Quarto 1.8 already bundles `axe-check.js`);
   - every message code has an explanation (MD-19);
   - the text names Stata only in Appendix C, checked by a word scan.

## 6. The README's rewrite, for the manual's release

- **The new README** is NEW TEXT 1 (`PUBLIC_RELEASE_PLAN.md` Section 5), with:
  - the manual's link filled in;
  - the side-load step naming the Releases page (NEW TEXT 5);
  - "Running an analysis in R" without the private-repository sentences (NEW TEXT 5);
  - the independence statement and the trademark notice, word for word (CLAUDE.md, "Stata in the public text");
  - MD-20's change to its opening sentence.
- **Its links, with a short README** (D-6):

  | Link | Target | Resolves in the package repository? |
  |---|---|---|
  | the Releases page | `https://github.com/DJLacombeTTU/raidermetrics/releases` | yes (absolute) |
  | the user manual | `https://djlacombettu.github.io/raidermetrics/` | yes, once public (absolute) |
  | NEWS.md | `NEWS.md` | yes (relative; in the package tree) |
  | the validation repository | `https://github.com/DJLacombeTTU/raidermetrics-validation/tree/release-<x.y.z>` | yes (absolute, pinned to the tag, D-6 (a)) |
  | LICENSE | `LICENSE` | yes (relative) |
  | the issue tracker | `https://github.com/DJLacombeTTU/raidermetrics/issues` | yes (absolute) |
  | jamovi | `https://www.jamovi.org` | yes (absolute) |

  The 104 relative links that do not resolve today all sit in the sections the manual or the validation repository takes over (MD-14), so none remains. Any link to the validation repository that a section keeps is written absolute at the release tag, by a script at release step 1 (D-6 (a)).
- **What moves where** (MD-14):
  - **Into the manual:**
    - "What it does now" and each analysis's section → Part II;
    - interactions, diagnostics, saving, opening plotted values → Part III;
    - "Outcomes with zeros or negative values" → Chapter 15;
    - "Installation" → Chapter 1;
    - "Running an analysis in R", "Using the syntax in R" (its prose) and "Relation to R defaults" → Chapter 22;
    - "Known behaviors and limitations" → each chapter's Messages section and Chapter 24;
    - "How it was validated" → Appendix B.
  - **Into Appendix C:** "Stata equivalence" and "Conventions: where raidermetrics follows Stata and where it differs".
  - **Into a new file in the validation repository, `R_EQUIVALENTS.md`:** the eleven R-equivalent blocks of "Using the syntax in R" (about 4,000 lines of R, with sandwich, lmtest, marginaleffects, ordinal, VGAM and plm), and "For developers". It stays out of the package tree, like the specifications.
    - The tests that read the README's blocks move to it in the same change: `helper-readme-terms.R`, `helper-readme-grids.R`, the `test-*-r-equivalent.R` files, and `test-crosscheck-marginaleffects.R` if it reads them.
    - Its `outputs-r` block moves with them.
    - Each test's expected count stays the same (standing rule 3: the search and its hits go in that phase's report).
  - **"How it was developed"** → the validation repository's front page, or `R_EQUIVALENTS.md`'s preface (the owner's choice at D5).
- **REVIEWERS.md** links to README sections that move; it is updated in the same change (it is not in the package tree).
- **Size:** the README falls from 500,821 bytes, 11 KiB under GitHub's 500 KiB truncation, to a few KiB.

*Note (D5c, 2026-12-08; MD-24):* the README's Documentation paragraph names the Quick Start Guide first, at the site's root (`https://djlacombettu.github.io/raidermetrics/`), as the place to start, and the Reference Manual, at `https://djlacombettu.github.io/raidermetrics/reference/`, for the details; the table's row "the user manual" now reads as those two addresses, both resolving once the repository is public.

*Note (D5b, 2026-12-07):* as built (Section 26.3): README.md is NEW TEXT 1, 2,870 bytes, with the five changes above and Section 6's links only. `R_EQUIVALENTS.md` also holds "Running an analysis in R" (with the `outputs-r` block) and "Relation to R defaults", word for word, besides the blocks, "Using the syntax in R" whole and "For developers"; "How it was developed" is its preface until the owner chooses. The README's facts that the manual lacks are listed in the D5b report for the owner, and stay in the README of `release-1.4.1`. One reader of the README was outside `tests/`: `validation/27_r_readme_defaults.R`, which now stops; its two-line fix waits for the owner (nothing in `validation/` changed).

*Note (the owner's decisions on D5b, 2026-12-08; Section 26.10):* "How it was developed" is on the validation repository's front page (`.github/README.md`), in an adapted text, and no longer in `R_EQUIVALENTS.md`. The README gained back the requirement line ("Requires jamovi 2.7.41 or later (solid series)."), the `upgrade = "never"` sentence, the copyright line and the e-mail contact, 3,302 bytes in all. Script 27 now reads `R_EQUIVALENTS.md`, its output byte-identical. The facts the manual lacks are recorded in Section 26.11, for a later manual phase.

## 7. The release that ships the manual

- **Version (MD-9): 1.5.0,** on `dev-1.5`. Every analysis becomes 1.5.0 if `00refs.yaml` is adopted (Section 3.7).
- **What changes in the package:**
  - **shipped:** README.md (Section 6); NEWS.md (a 1.5.0 entry); `jamovi/00refs.yaml` and the eleven `*.r.yaml` with their generated `R/00jmv.R` and `R/*.h.R` (MD-8); `DESCRIPTION`'s version and `jamovi/0000.yaml`'s version and date;
  - **not shipped:** CITATION.cff (MD-15), `manual/`, `MANUAL_SPEC.md`, `R_EQUIVALENTS.md`, the moved tests, `test-manual-examples.R`, the screenshot driver and its shot list;
  - **UI items:** if `00refs.yaml` is adopted, one item per analysis checks the References section's text and link (in both series), and the full suite's counts change by those items only.
- **The gate's form (MD-10):** 1.2.1's form, from a fresh clone of the pushed commit, with no pipeline reruns (nothing in `validation/` changes): the setup, `test_local()`, the stall check, the full UI suite in 2.7.41 and 28.14, with standing items (a) to (f). **Plus the manual:** the clone builds its pinned R library and renders the book, web and PDF, from its own checkout, and runs Section 5's checks. Expected about 12 to 12.5 h, like the 1.4.0 and 1.4.1 gates, plus about 0.5 h for the manual. The gate's report records the rendered book's file list and the PDF's SHA-256 (the PDF embeds a date, so it is compared by its veraPDF result and text, not by bytes).
- **Release step 3:** as usual: documentation fixes, `main` fast-forwarded to `dev-1.5`, the tag `release-1.5.0`, `main`'s 2.7.41 build installed, the pushes on the owner's word.
- **Publishing (release step 4, on the owner's word), in this order:**
  1. **the two public commits** of 1.5.0 on top of 1.4.1's, their tags, the build check, and the GitHub Release with the two `.jmo` files **and the manual's PDF** (MD-7);
  2. **the Pages branch:** the rendered site committed to `gh-pages` (MD-6); the owner sets Settings > Pages;
  3. **R9b's deferred step 13:** the owner makes both repositories public; the anonymous checks (200, 200 and 404; the front pages; every Release asset's SHA-256, 1.4.1's and 1.5.0's);
  4. **the deferred install check:** `remotes::install_github("DJLacombeTTU/raidermetrics@release-1.5.0", upgrade = "never")` in a new library, then `ols_fit()` on `sim_ols`;
  5. **the site's check:** the manual opens anonymously at its Pages address, and the link from inside jamovi (`00refs.yaml`) reaches it;
  6. **Zenodo** (Section 3.5): the owner switches the repository on. Because 1.5.0's Release was created before that, the first DOI comes with the next GitHub Release (MD-15);
  7. **R10:** the jamovi library submission, now that the manual is live; the upstream reports; the debrief.

*Note (D5b, 2026-12-07):* as built (Section 26): `00refs.yaml` is adopted; the UI items are drafted but not in the item files, since no runner check reads the References section (Section 26.2), and wait for the owner. CITATION.cff is not shipped, but belongs in the public package repository's tree (Section 26.9). The build checks are `manual/tools/check_build.mjs`, run after `render.ps1`.

*Note (the owner's decisions on D5b, 2026-12-08; Section 26.10):*
- **The References items:** the runner check and the eleven items are approved as drafted (Section 26.2, the drafts in `jamovi_dev\d5b_work\ui_draft\`). They are run targeted in both series in the 1.5.0 retake's console session (D6), and committed there; the full suite's counts then change by those items only.
- **The gate reruns script 27 alone:** `validation/27_r_readme_defaults.R`, with `RAIDERMETRICS_REF_DIR` set to a scratch folder in the command that starts it, its `27_r_readme_defaults.csv` compared with the committed file byte for byte (SHA-256 `48e18887c386479fd53c9af678f75de1c2055df6b605a13dac2182def585be11`). No other pipeline is rerun.
- **`CITATION.cff`** is in Publishing's package tree (CLAUDE.md, "Releasing a version", step 4), and `R/00jmv.R` is checked out with LF (`.gitattributes`).

*Note (D5c, 2026-12-08; MD-24):* **the site's layout and the Release's PDFs.**
- **The site:** the guide's web book is the site's root (`https://djlacombettu.github.io/raidermetrics/`), the Reference Manual's is under `/reference/`, and `/quick/` redirects to the root. `render.ps1` renders the manual into `manual/_reference`, the guide into `manual/_book`, and then copies the manual to `_book/reference` and writes the redirect; the `gh-pages` commit (Publishing, item 2) takes `_book` whole. Every link to the root (the References entry, the README, `CITATION.cff`) lands on the guide.
- **The GitHub Release:** both PDFs, the guide's first, `raidermetrics_quick_start_guide.pdf` and `raidermetrics_reference_manual.pdf`, with the two `.jmo` files, each with its SHA-256 in the notes; CLAUDE.md's "Publishing" names both.
- **The gate's report** records both PDFs (their veraPDF results and text, not their bytes) and both page counts; the site check (Publishing, item 5) opens the guide at the root and the Reference Manual at `/reference/`, and follows both References entries from inside jamovi.

*Note (D5d, 2026-12-08; MD-23):* **the Quick Start Guide ships with the manual.**
- **The site:** the guide's web pages are part of the rendered site, under `/quick/` (`https://djlacombettu.github.io/raidermetrics/quick/`), committed to `gh-pages` with the manual's (Publishing, item 2). `render.ps1` renders both, so the gate's clone renders and checks both (MD-10).
- **The GitHub Release:** the guide's PDF, `raidermetrics_quick_start_guide.pdf`, is attached with the manual's PDF and the two `.jmo` files (Publishing, item 1), with its SHA-256 in the notes as the others'. CLAUDE.md's "Publishing" names the Release's assets: adding the guide there is a CLAUDE.md change, for the owner.
- **The gate's report** records the guide's PDF beside the manual's (its veraPDF result and text, not its bytes), and its page count.
- **Not shipped in the `.jmo`:** everything of the guide is under `manual/`, which `.Rbuildignore` and `R CMD INSTALL` keep out (Section 9).

*Note (release step 3, 2026-12-12):* the gate took 11 h 59 min in one run, with the manual's render and checks 9 min of it, against the "about 12 to 12.5 h … plus about 0.5 h" above (Section 32). Release step 3 ran as its own session (Section 33), so Publishing, items 1 to 7 above, is what remains of D8 (Section 8).

## 8. The phases

Times are wall-clock estimates for the session's work, not the owner's.

| Phase | Work | Run time | Stops |
|---|---|---|---|
| **D0** | This plan, the tool check, the outline and the design sample | about 2.5 to 3.5 h | the owner reviews the outline and the sample, and settles Section 10 |
| **D1** | Setup and probes: the merge of `dev-1.4` (MD-1); Quarto installed and pinned (MD-2) and veraPDF; the PDF route probe (MD-3); the `manual/` skeleton with the brand file, fonts and helpers (from the sample); the pinned R library (MD-16); the messages-catalog generator (MD-19); the `00refs.yaml` probe in 2.7.41 and 28.14, from a scratch build, nothing committed in `jamovi/` (MD-8) | about 4 to 5 h | report; DECISION NEEDED if a probe fails |
| **D2** | The screenshot run: `uitest/manual_shots.mjs` and `manual/shots.yaml` (developed on a few shots), then all 70 shots in jamovi 2.7.41 on the console, the computer not used | about 3 h of development, then about 1 to 1.5 h of run | report, with every image opened and listed (CLAUDE.md, "Screenshots for a report") |
| **D3a** | Chapters: Preface, 1 to 5 | about 4 to 5 h | report |
| **D3b** | Chapters 6 to 10 | about 4 to 5 h | report |
| **D3c** | Chapters 11 to 14 | about 4 h | report |
| **D3d** | Chapters 15 to 24 and the appendices | about 5 to 6 h | report |
| **D3e** | The retake run (Section 15): the retakes, the new shots and the caption fixes with `uitest/manual_shots.mjs`, in jamovi 2.7.41 on the console, under D2's session rules; the chapters switched from `rm_shot_pending()` to `rm_shot()`; the on-screen checks of Section 15 confirmed or the text corrected; and, for each analysis, **the driver carries out the quick start's minimum steps** (`manual/quickstart.yaml`) in jamovi and confirms that the results appear (the owner, 2026-12-07) | about 3 to 4 h | report, with every image opened and listed |
| **D3f** | **An independent audit** (the owner, 2026-12-07): a fresh session, reading a separate clone and writing none of the manual, checks every claim about the module against the code and the specifications; consistency across chapters; every statistical reading against the writing standard (Section 12); every caption, marker and alt text against its image; spelling (American English) and grammar; cross-reference targets; and the PDF's layout. It reports its findings ranked by severity, without fixing any | about 4 to 6 h | the audit's report |
| **D3g** | The fix phase: the audit's findings fixed, in the order of their severity, each with its change listed; a render and the checks of Section 5 | about 2 to 4 h | report |
| **D4** | The owner's review round, then the revisions | the owner's time; then about 2 to 4 h | the owner approves the text |
| **D5** | The release's code and checks: `00refs.yaml` and its UI items; the `binreg` usage-line fix and `test-usage-lines.R` (Section 10.5); README (Section 6) with `R_EQUIVALENTS.md` and the moved tests; `test-manual-examples.R`; CITATION.cff; the build checks of Section 5 (links, alt text, veraPDF, axe, the Stata word scan); one full suite | about 5 to 7 h | report |
| **D5d** | The raidermetrics Quick Start Guide (MD-23, Section 10.12): the profile, the guide's text from the manual's sources, the fragments, the `fix` field, the cross-links, the build checks extended; the screenshot audit of both documents, its crops, the guide's new shots and the clean mode's specification for D6 (Section 15) | about 3 to 5 h | report |
| **D5c** | MD-24 (Section 10.13): the guide at the site's root and the Reference Manual at `/reference/`, the names, the two References entries, the limitations and out-of-scope catalog in both documents, Appendix B's Monte Carlo sentences and Appendix E on the bundled data sets, the Preface's sentence on how the statements were checked; one full suite | about 4 to 6 h | report |
| **D5e** | **An independent audit of the guide** (MD-24, decision 5), as D3f audited the manual: a fresh session reading a separate clone, writing nothing, checks the guide's every statement against the code, the Reference Manual and the writing standard, its links, captions and alt text, and its PDF's layout; findings ranked by severity, none fixed | about 3 to 4 h | the audit's report |
| **D5f** | **The owner's read of the guide** (not of the Reference Manual), then **a small fix pass**: D5e's findings and the owner's changes, each listed, with a render and the build checks, before D6 | the owner's time; then about 1 to 3 h | report |
| **D6** | Release step 1: version 1.5.0, NEWS, the documents; **the clean mode of the screenshot driver** (Section 15), built and tested on a few shots, then **every shot of both documents retaken in clean mode** with the 1.5.0 build, the guide's nine new shots and the References items included; commit and push | about 1.5 h, plus the retake run | report, with the gate's instructions and every image opened and listed |
| **D7** | The gate (Section 7) | about 12.5 to 13 h | the gate's report |
| **D8** | Release step 3, then Publishing (Section 7) | about 1 h, then about 2 to 3 h, the owner present for the GitHub steps | the owner's word at each GitHub step |

*Note (release step 3, 2026-12-12):* D7 took 11 h 59 min, against its row's 12.5 to 13 h (Section 32). Release step 3 ran on 2026-12-12 as a session of its own (Section 33). D8 is now Publishing alone: the GitHub Release with the two `.jmo` files and both documents' PDFs, the site (the guide at the root, the Reference Manual at `/reference/`), the two public repositories and Zenodo (Section 7).

*Note (D3e, 2026-12-07), for the release (D6 or D7):* **every shot is retaken with the 1.5.0 build** and compared with D3e's, shot by shot. `rm_shot()` stops the render when `shots.yaml`'s `version` differs from the edition, so the edition 1.5.0 cannot render with the shots of 1.4.1; the retake changes `version`, and any difference in a panel or a table between the two builds is reviewed before the PNGs are committed. The same retake adds a widened results shot for each two-pane `-marginal` or margins-plot shot that D3f finds illegible at the text width (the owner, Section 10.10); there is no separate console run for them.

*Note (D3g, 2026-12-07), the owner's rule:* **every module fix in 1.5.0 updates the manual's text in the same commit**, so that the manual never describes a module that no longer exists: the text that Section 24.4's module list names for the fix, and any other passage, catalog entry, explanation or screenshot caption that describes the old behavior. `options_map.R --check` and every check chunk must pass after the commit, and the render with them.

## 9. Where the sources live, and how an edition maps to a release

- **In this repository:** a top-level folder, `manual/` (MD-4), holding `_quarto.yml`, `_brand.yml`, the chapters (`*.qmd`), `R/` (the helpers), `examples/` (each chapter's calls), `images/raw/` (the screenshots) with `shots.yaml`, `messages/` (the explanations), `fonts/` (the font files and their license), `r_manual_packages.csv` and its setup script, and its own `.gitignore` (`_book/`, `_freeze/`, `.quarto/`, `/images/*.svg`).
  *Note (D1, 2026-12-06):* the skeleton as built adds `_quarto-pdf.yml` (the PDF's single-document profile), `styles/` (the SCSS and the Typst header and body rules), `filters/` (two Lua filters for the PDF), `shots.schema.json`, `render.ps1` (the build) and a README; the chapters are in `chapters/`, and `messages/` holds the generator and its generated data too (Section 13.6).
- **Kept out of the package:**
  - `.Rbuildignore` gains `^manual$` (with this plan, D0 adds `^MANUAL_SPEC\.md$`);
  - the jamovi compiler copies the folder into its staging but `R CMD INSTALL` does not install it, so the `.jmo` listing after the first build confirms it is absent (hard rule 7);
  - `manual/` is not in "Publishing"'s package-tree list, so the package repository never holds it.
- **Public:** the sources are in the validation repository, which holds each release's whole tree (MD-5). The rendered book is on the package repository's `gh-pages` branch (MD-6).
- **An edition is a release:**
  - the edition's version is the module's (`_quarto.yml` and the helper's check);
  - it is rendered from `release-<x.y.z>` at Publishing;
  - the `gh-pages` commit's message names the tag and the commit;
  - the PDF is attached to that tag's GitHub Release;
  - the site shows the current edition (MD-7).
- **A release with no change to the manual** still rebuilds it (the owner's decision), so its colophon and every number are that release's.

## 10. Decisions for the owner

| ID | Question | Options | Recommendation |
|---|---|---|---|
| **MD-1** | **`dev-1.4`'s four documentation commits** (`45c8460`, `0e1fa20`, `e9d6e31`, `a3f4e3c`: `PUBLIC_RELEASE_PLAN.md`, CLAUDE.md's R9 notes and manual decisions, `.github/README.md`, one line of `uitest/README.md`) are not on `dev-1.5`, which D0 branched from `main` as its prompt said. `main` is an ancestor of `dev-1.4`, and the four commits change only Markdown | (a) Merge `dev-1.4` into `dev-1.5` at the start of D1, an ordinary merge the owner approves (no history rewritten). (b) Leave them, and merge before release step 1. (c) Abandon `dev-1.5` before anything else is committed and branch again from `dev-1.4` (D0's commit then rebased or redone: a history change, so not recommended) | **(a).** D1 onward needs CLAUDE.md's manual decisions and Publishing step on the branch, and the release must carry them to `main` |
| **MD-2** | **The Quarto version.** 1.8.27 cannot render a Typst book, set `pdf-standard`, or pass alt text to Typst (Section 3.1) | (a) Install the current stable Quarto (1.11.x, or whatever is current at D1), per-user, and pin its version in `manual/_quarto.yml`'s comment and in a pre-render check. (b) The oldest release with the features, 1.9.38. (c) Keep 1.8.27: no tagged PDF | **(a).** The newest release has the latest Typst-book fixes; it is pinned, so an edition is reproducible |
| **MD-3** | **The PDF route** | (a) Typst UA-1; the book form or the single-document form, by D1's probe. (b) Typst untagged. (c) LuaLaTeX UA-2, which needs four MiKTeX packages (AutoInstall would install them at the first render) | **(a)**, with (c) as the fallback if neither form passes veraPDF |
| **MD-4** | **The sources folder's name** | (a) `manual/`. (b) `docs/` (GitHub's README lookup also reads `docs/`, and Pages' "docs folder" route uses that name, which this plan does not). (c) `book/` | **(a)** |
| **MD-5** | **Where the sources are public** | (a) In the validation repository (the whole tree, as now), not in the package repository. (b) Also in the package repository, which then holds more than "the package files only" | **(a).** It keeps decision 2 of 2026-12-05 |
| **MD-6** | **The Pages build route** | (a) Rendered locally from the tag at Publishing, committed to `gh-pages` with `git`. (b) A GitHub Action with `freeze` (the package repository would need the sources). (c) `quarto publish gh-pages` | **(a)** (Section 3.6) |
| **MD-7** | **Editions on the site** | (a) The current edition at the site's root; each edition's PDF attached to its GitHub Release. (b) Every edition in its own folder (`/1.5.0/`), the root redirecting to the latest | **(a).** One live edition, so search engines index no stale pages; every edition stays available as a PDF |
| **MD-8** | **`00refs.yaml`** (Section 3.7) | (a) Adopt it, one entry for the manual attached at each results file's top level, after D1's probe. (b) No link from inside jamovi | **(a)**, as the owner decided, subject to the probe; if the probe finds the URL cannot be opened from jamovi, the decision returns to the owner |
| **MD-9** | **The version** | (a) 1.5.0, with `00refs.yaml` (every analysis gains a results element). (b) 1.4.2, without it | **(a)** |
| **MD-10** | **The gate's form** | (a) 1.2.1's form plus the manual's render and checks in the clone. (b) The same without the manual's checks, which then run only in D5 | **(a)** |
| **MD-11** | **The screenshot method** (Section 3.4) | (a) A driver beside the UI runner, raw PNGs and element boxes committed, markers overlaid as SVG at build time. (b) Markers drawn into the PNGs once by a script. (c) Screenshots taken by hand | **(a).** The marker positions come from jamovi, and a retake needs no hand work |
| **MD-12** | **The chapter order** | (a) Part I (getting started and "How every analysis works"); Part II, the analyses in menu order; Part III, the shared features; Part IV, reference. (b) The shared features before the analyses. (c) The analyses grouped by outcome type (continuous, categorical, counts, limited, panel) | **(a).** The menu order is what a user sees; the analysis chapters link forward to Part III |
| **MD-13** | **Zero inflation, and the Tobit family** | (a) Zero inflation in full in Chapter 9, Chapter 10 giving its differences; Tobit, Truncated and Interval one chapter each. (b) A separate chapter on zero inflation (not "one chapter per analysis") | **(a)**. *Amended by MD-22 (the owner, D3b prompt, 2026-12-06):* Chapter 10 explains zero inflation in full itself, not as its differences from Chapter 9. Zero inflation's options and tables are written once in `manual/options/shared.yaml` (`zi-section`, `zi-options`, `zi-effects`, `tbl-zi-coefs`, `tbl-zi`) and used in both chapters, with slots where Negative Binomial differs (Section 19.3) |
| **MD-14** | **Where the README's long sections go** (Section 6) | (a) User sections into the manual; the Stata sections into Appendix C; the R-equivalent blocks and "For developers" into `R_EQUIVALENTS.md` in the validation repository, with the tests that read them moved in the same change. (b) The R-equivalent blocks into the manual as an appendix (the book would then need the validation packages to render) | **(a)** |
| **MD-15** | **The DOI**, which Zenodo can mint only once the repository is public, after the manual's release (Section 3.5) | (a) 1.5.0's edition and CITATION.cff give the citation without a DOI, and say the DOI is on the package repository's Releases page and Zenodo record; the next release adds the concept DOI to CITATION.cff, the README and the manual. (b) Reserve a DOI by hand on Zenodo (not through GitHub) and print it in 1.5.0; the GitHub integration would then mint different DOIs. (c) Go public and switch Zenodo on before the manual's release (against the R9b decision to go public with the manual) | **(a)** |
| **MD-16** | **The R library that builds the book** | (a) A pinned library (`manual/r_manual_packages.csv`, a setup script, `RM_MANUAL_LIB`), as for validation. (b) The main R library | **(a).** A gate's clone renders the same book |
| **MD-17** | **The typeface** | (a) Noto Sans and Noto Sans Mono (SIL Open Font License), their files in `manual/fonts/` with the license, served with the site and embedded in the PDF. (b) Source Sans 3 (also OFL). (c) The reader's system fonts on the web, with no PDF match | **(a).** The sample uses it; one file set serves both formats |
| **MD-18** | **Math and scripts on the web.** The sample's page loads MathJax from `cdn.jsdelivr.net` and a polyfill from `cdnjs.cloudflare.com`, Quarto's defaults | (a) Self-host MathJax with the site (`html-math-method` with a local URL), and drop the polyfill. (b) Keep the CDNs | **(a).** No third-party request when a student opens the manual, and the site works offline |
| **MD-19** | **The messages catalog**, said in the D0 prompt to be "generated from the code, as decided", a decision no file records (Section 2) | (a) Generated: a script reads `R/` with R's parser, collects each message code's `.()` texts with their placeholders, and joins them with hand-written explanations in `manual/messages/explanations.yaml`. The build fails on a code with no explanation, or an explanation for a code that no longer exists. (b) Written by hand | **(a),** and the owner's confirmation recorded here. No message names Stata (0 of the `.()` strings), so the catalog keeps the one-appendix rule |
| **MD-20** | **NEW TEXT 1's Stata wording.** Its opening says "with Stata's conventions". The README is outside the manual's one-appendix rule, but the owner's rule for public text asks for factual description, never wording that suggests certification. The README's present "Purpose" ("help students move from Stata to R … match those of the corresponding Stata command") goes with the rewrite | (a) "… validated against Stata 19 and against independent R implementations …" in the opening, the rest of NEW TEXT 1 unchanged. (b) NEW TEXT 1 as drafted | **(a)** |
| **MD-21** | **The sample's design details** (Section 11.3): muted red `#A6463F`; markers as blue discs with a gold ring and white numerals; a gold rule under chapter titles; jamovi-like tables (horizontal rules); inline code in dark blue `#2E5282` | (a) As in the sample. (b) As the owner adjusts them | **(a),** unless the owner prefers otherwise on seeing the sample |

### 10.1 The owner's decisions on D0 (2026-12-06)

1. **MD-1 to MD-21 as recommended,** with these specifics:
   - **MD-2:** the current stable Quarto (1.9 or later), per-user, its version recorded and pinned (the build checks it); veraPDF per-user too, and a per-user Java runtime if it needs one. Anything that needs administrator rights is a stop.
   - **MD-8:** decided only after D1's probe; the owner sees the References section in both jamovi series first (screenshots).
   - **MD-17 and MD-21:** the original colors stay (blue `#3E6DA9`, gold `#E6AC40` for accents only, muted red `#A6463F` for the Warning), with Noto Sans. Noto Sans Math (OFL) is tested for equations, in the PDF and on the web; if the web's math renderer cannot use it self-hosted, D1 reports that and keeps the renderer's default.
   - **MD-19 confirmed:** the messages catalog is generated from the code, with a hand-written explanation for each message.
   - **MD-20:** NEW TEXT 1 says "Validated against Stata 19 and against independent R implementations" instead of "with Stata's conventions".
2. **Four design adjustments,** so that the PDF matches the web design: the PDF's body text ragged-right; the PDF's marker list with the numbered blue discs; one rule for table widths in both formats; the callout icons in the PDF too, if Typst allows.
3. **The writing standard** (Section 12), which every chapter phase follows.

### 10.2 The owner's decisions on D1 (2026-12-06)

1. **MD-8: adopt `00refs.yaml`, in D5.** The entry names the edition: "raidermetrics user manual (edition <version>)".
2. **Math on the web: option (a),** MathML drawn by the browser in Noto Sans Math, with the PDF in Noto Sans Math too (Section 13.9), **on the condition that the prime in x′β renders correctly.** D2 or D3 tests an explicit-superscript prime and transpose notation in Chrome, Edge and Firefox. If neither works, the fallback is **(c):** self-hosted MathJax on the web and Typst's default math font in the PDF.
   *Note (D2, 2026-12-06):* tested in headless Chrome 158 and Edge 158; Firefox is not installed on this machine and was not installed. The two browsers draw the page identically (Section 14.1). The explicit prime is drawn but tiny, and the transpose notation is clean. For the owner (D2's report, DECISION NEEDED 1).
3. **D1's three choices are accepted** (Section 13.10): Quarto 1.11.9 as a portable copy in `jamovi_dev\tools`; `rm-edition: "1.4.1"` until release step 1; MathML in Noto Sans Math in the skeleton.
4. **Three presentation notes** for the chapter phases (Section 12.1).

### 10.3 The owner's decisions on D2 (2026-12-06)

1. **Math notation: option (a) with transpose notation,** x⊤β (`x_i^{\top}\beta`), throughout the manual: MathML in Noto Sans Math on the web, Noto Sans Math in the PDF, the skeleton as built. The prime notation is not used in the manual (Section 14.1).
2. **D2's choices 1 to 3 accepted** (Section 14.6): the Recent list emptied for the run; the shots that show less than the outline names; the check of every PNG through its preview.
3. **Choice 4 redirected:** a shot whose table is cut off by the window is retaken with jamovi's options panel hidden, so that the results use the full width. Where the shot's panel markers are needed, the panel view stays as a second shot. Not now: the shots go on a retake list (Section 15), which the chapter phases add to, for one retake run after the chapters.
4. **Crops for legibility** (Section 12.1): each chapter crops its shot, at build time, to the region the text discusses.
5. **`uitest/README.md`** names `manual_shots.mjs` in its table of files, in D2's commit.

### 10.4 The owner's decisions on D3a (2026-12-06)

1. **On D3a's nine choices** (Section 18.6):
   - **accepted:** 1, 3, 4, 7, 8 and 9;
   - **choice 2 is superseded** by decision 3 (shared options are explained in full in each chapter, not in one sentence with a link);
   - **choice 5 is redirected.** Each Messages entry leads with **the message as the user sees it in jamovi** (from the catalog's `messages` field: its text, or its opening words if it is long; a code with several wordings, such as singular and plural, shows the general one; a placeholder `{}` shown as a short description in italics, such as *the variable's name*). Then the parenthetical **(Stops the analysis.)** or **(Shown with the results.)**, kept as now. Then the explanation. The internal code does not appear in the text: it stays only as a hidden anchor (`#msg-<code>`), so other chapters and Chapter 24 can link to the entry. `rm_messages()` changes accordingly;
   - **choice 6 is modified.** Each analysis chapter lists every code its analysis can raise, **the shared features' codes included** (terms, margins, plots, elasticities, Save), since a chapter must stand alone (decision 3);
   - **the four style files** outside D3a's list (`styles/rm-header.typ`, `styles/manual.scss`, `styles/rm-body.typ`, `filters/markers.lua`) are kept.
2. **The PDF:** figure, table and equation numbers by chapter in the PDF, matching the web (Figure 5.1, not Figure 9); the Part titles in the PDF (D1's open item). `render.ps1` may be changed for both, and veraPDF UA-1 must still pass.
3. **MD-22, self-contained chapters** (the owner's words):
   - **The rule:** each analysis chapter is self-contained. A reader who opens only that chapter can run the analysis, choose every option, and read every table and plot, assuming only Part I (installing, opening data, running an analysis). Each analysis chapter says so in one line at its start, pointing to Part I.
   - **Every option is explained in full in the chapter, the shared ones included** (the variable boxes, the Model section, standard errors, weights, the confidence interval, Marginal Effects, Tests, Plots, Save): what it does, its default and range, what it changes in the results, on **this analysis's scale** (a probability, an expected count, a share, a latent index), and the message it can give.
   - **Every table and plot is read in full in the chapter,** the shared ones included (the marginal-effects tables, the tests, the plotted-values tables): its columns, its footnotes, what it shows and what it does not.
   - **One source for shared text.** So that eleven chapters do not drift apart, each shared option's and shared table's explanation is written **once**, in a new catalog (`manual/options/shared.yaml`), as a prose paragraph with slots for what varies by analysis (the scale, the outcome's name, the statistic). A helper (`rm_shared()`, in `manual/R/`) renders it in each chapter; the build stops on a missing entry or an unfilled slot. Write the entries so that they read as natural prose in every analysis. Where an option behaves differently in one analysis, the chapter writes its own paragraph instead of the catalog's; list each such override in the report. The worked example and its interpretation stay hand-written in each chapter.
   - **Screenshots, each taken with the chapter's own model,** so that the numbers on screen match the text. Every analysis chapter shows: (1) the options panel; (2) the results; (3) **the Marginal Effects section open** in the panel, with the Average Marginal Effects table in the results, markers on the section header (where to find it), the effect types, the conditional-effects boxes and the elasticities (id `<analysis>-marginal`); (4) **the Plots section with the margins plot,** markers on the option and the plot; (5) the analysis's own shots (classification, ROC, diagnostics, and so on).
   - **Cross-references become optional.** A reference to another chapter may point to more depth ("Chapter 16 explains how the delta method gives these standard errors"), but no sentence may depend on it. Remove "the same options as in Linear Regression" and every reading that sends the reader elsewhere.
   - **Part III is redefined** as optional depth across analyses: the theory behind a feature, choosing among its variants, how it differs across analyses, and the Model Builder in depth. Nobody needs Part III to use an analysis.
   - **Coverage.** Section 17's generator gains a per-chapter check: every user-visible option, table and plot of an analysis has its cover mark **in that analysis's own chapter**; a mark elsewhere does not count for it.
   - **Length.** Section 16's targets will rise; each chapter's words are reported and the new target set from Chapters 4 and 5.
4. **Everything is recorded in this file:** MD-22 here; Section 16 rewritten for decisions 1 and 3, so that D3b to D3d follow it; Section 17's per-chapter check; Sections 4.3 and 4.5; Section 15's additions; and Section 18.7.

### 10.5 The owner's decisions on the quick starts (2026-12-06)

1. **The quick starts** (Section 16, "The quick start"; Chapter 25, Section 4.4): the chapters' text kept as it was, with a quick start added at the top of each analysis chapter and the Quick reference chapter in Part IV, from one source, `manual/quickstart.yaml`. Built for Linear and Binary Regression in the D3a revision; the other nine are written with their chapters (D3b and D3c).
2. **The seven choices** of the quick starts' report (`jamovi_dev\reports\2026-12-06_1953_D3a-quickstarts.md`) are accepted: the chapter's quick start on a PDF page of its own; the panel's own labels; the R call written in `quickstart.yaml` and run at build time; the checkboxes that act only once another is ticked named apart; the Quick reference as Chapter 25; the options often changed and the tables to read first; the kinds of outcome of the "Which analysis?" table.
3. **The `binreg` usage-line defect is fixed in 1.5.0, not by a patch release** (standing rule 7). The first R usage example of `jamovi/binreg.a.yaml`, `binreg(data, dep = "ybin", covs = c("x1", "x2"), factors = "f1")`, stops with `argument "eventLevel" is missing, with no default`, since the argument has no default (the README says so); the line is also in the generated `R/binreg.h.R` (line 1715 at `7a1e485`). Found by the quick starts' helper, which ran each usage line on its bundled data set. **For D5:**
   - the line gains `eventLevel = NULL` (with `dep = "ybin_f"` or `"ybin"`, whichever the test shows the bundled `sim_binary` supports), and `jmvtools::prepare()` regenerates `R/binreg.h.R`, committed with it (CLAUDE.md, "Compatibility and dependencies");
   - **a new test,** `tests/testthat/test-usage-lines.R`, runs every usage line of every analysis's `.a.yaml` (`description: R: usage:`, each line, eleven analyses) on its bundled data set as `data` (`data/*.omv`, read as the suite reads them), and fails on any error; the map from analysis to data set is in the test, and an analysis whose lines name variables that no bundled data set holds fails the test rather than skipping (standing rule 5: no new skip);
   - standing rule 3: the old line's other copies are searched for (R/, tests/, uitest/, validation/, the README and the specifications) and updated in the same change;
   - Binary Regression's analysis version stays 1.4.0: the usage text is neither an option nor a result (CLAUDE.md, "YAML");
   - the NEWS entry of 1.5.0 (D6) names the fix.

### 10.6 The owner's decisions on D3b (2026-12-06)

1. **D3b approved,** with its sixteen choices accepted as listed in Section 19.6: among them the proportional odds model as Ordered Regression's worked example, the fragments of the shared catalog, the four overrides, the six rewritten shared explanations, the two added shots of Chapter 10, the two retakes for legibility, the scrolling region for wide web tables and `--check` scoped to the analyses named.
2. **The commit and push** of D3b as "Manual D3b: Chapters 6 to 10".

### 10.7 The owner's decisions on D3c (2026-12-07)

1. **D3c approved,** with its fifteen choices accepted as listed in Section 20.6.
2. **The Panel Regression predictive-margins defect is fixed in 1.5.0, not by a patch release** (standing rule 7; Section 20.4). Under fixed effects, a factor omitted as time-invariant (`region` on the bundled panel) shows its reference level's predictive margin with an SE of about $10^{-8}$, a $z$ of about $10^9$ and p = 0, beside its other levels' "omitted". **For D5:**
   - a factor omitted from the model is shown as omitted at every level of Predictive margins, with the Notice the coefficients use;
   - investigate a general guard, so that a standard error that is zero to numerical precision gives a blank $z$ and p with a footnote;
   - tests for both;
   - standing rule 3 applies to any Notice or footnote the fix adds or changes, and the NEWS entry of 1.5.0 (D6) names the fix.
3. **For D3d:**
   - write the two empty explanations, `base_level_not_found` and `constraint_test_wald_weights`, so that D5's build check, which fails on an empty explanation, passes;
   - move the outcome-transformation text (the option and its three tables) into the shared catalog, used by Chapters 4 and 14 (Section 20.6, choice 2).
4. **The normality test's bootstrap p-values** printed in Chapters 11 and 13 were checked against what a user running the example sees, before the commit. They are fixed: the layer (`R/diag_layer.R`, line 418) and the examples both call `limreg_diag_cm()` with the Seed option, 12345 by default, and that function sets the seed with the generator's kinds named (`set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")`) and restores the caller's random-number state on exit (`R/limreg_diag.R`, lines 280 to 289). The shared entry `lim-cm` already says that the same seed and replicates always give the same p-value. No text changed and no render was needed.
5. **The commit and push** of D3c as "Manual D3c: Chapters 11 to 14".

### 10.8 The owner's decisions on D3d (2026-12-07)

1. **D3d approved,** with its seventeen choices accepted as listed in Section 21.7.
2. **One fix before the commit:** Appendix C's first sentence printed "Appendix B (Appendix B)". The cause was a reference written both as text and as a link ("Appendix B (@sec-checking)"), which renders as the appendix's name twice. A search of the whole book in both formats, for a chapter, appendix or section name followed by the same name in parentheses, found three such references (Chapter 17, Appendices B and C), all fixed by keeping the link alone (Section 21.8).
3. **Two phases after the retake run and before D4** (Section 8): an independent audit (D3f), by a fresh session reading a separate clone and writing none of the manual, which reports its findings ranked by severity without fixing them; then a fix phase (D3g).
4. **The retake run carries out each quick start's minimum steps** in jamovi and confirms that the results appear (Sections 8 and 15).
5. **The commit and push** of D3d as "Manual D3d: Part III, Part IV and the appendices".

### 10.9 The owner's decisions during D3e (2026-12-07)

1. **The second shot of each legibility split** gets its own `rm_shot()` call in the chapter, right after the first's, though D3e otherwise changes the chapters only to replace the pending calls and remove overrides; no wording changes.
2. **`nbreg-score-test` is dropped** from `shots.yaml`, with its PNG and JSON, so that every committed shot is used.

### 10.10 The owner's decisions on D3e (2026-12-07)

1. **D3e approved,** with its ten choices accepted as listed in Section 22.6.
2. **For D3g:** the second shots that show results but landed in options-panel sections move to their results sections (Section 22.7, item 5).
3. **For D3f and the release:** D3f judges the legibility of the two-pane `-marginal` and margins-plot shots. Any that need a widened results shot get it in the full retake with the 1.5.0 build (Section 8's note), not in a separate console run.
4. **The commit and push** of D3e as "Manual D3e: the retake run".

### 10.11 The owner's decisions on D3g (2026-12-07)

1. **The decision list of Section 24.5:** items 1 to 10 and 12 to 20 as recommended: S2-01 option (a), S1-35 and S2-29 option (a), S1-43 option (A) now. **S5-19:** yes. **S5-01:** keep "tick". **S3-77:** disclose the accepted rerun. **S3-80:** noted for D8 (a Publishing step that writes the DOI into each Release's notes).
2. **Item 11 (S3-09),** from the owner's comparison with jamovi's five documentation pages: the UI steps, the functions table and the recipes are fine. Four passages of Chapter 23 are rewritten, their facts kept, with the manual's own examples from the bundled data and its own order: (1) "The parts of a formula", in another order than the documentation's (numbers, variable names, text values, operators, functions) and without its `reaction time` example; (2) the transformed-variable example (the documentation's `7 - $source` on a 6-point scale); (3) the recoding paragraph, with Interval Regression's contribution-rate bands instead of the documentation's `$source >= 85`; (4) the opening of "Row functions and column functions", with household income and the panel instead of `MEAN(A, B, C)` and `VMEAN(A)`.
3. **The filter conflict:** Chapter 23 says a column function can be used inside a filter, and that jamovi refuses a filter referring to a computed variable that uses one; jamovi's current Filtering Data page says variable functions "cannot be used directly inside a filter expression". Settled from jamovi 2.7.41's installed files, and added to the 1.5.0 retake's on-screen checks either way (Section 24.9).
4. **D3g's nine choices** (Section 24.8) are accepted.
5. **The module list (Section 24.4): every item is fixed in 1.5.0,** S1-34 (the weights label) and S1-35 (the range) included. **S1-43:** no change to the statistic, so that the module keeps matching Stata's `xttest0`. In 1.5.0 the module adds a Notice when the one-sided score has the wrong sign (residuals negatively correlated within units), saying that the test's evidence does not point toward unit effects and that its p-value does not apply there. The Notice's explanation, Chapter 14's sentence and the module's tests are updated in the same commit, with a test case built from the D3g verifier's data (`jamovi_dev\d3g_work\verify\scratch_b6\p3.R`).
6. **The commit and push** of D3g as "Manual D3g: fixes from the audit", after the decisions are applied, re-rendered and rechecked.

### 10.12 MD-23: the raidermetrics Quick Start Guide (the owner, 2026-12-08)

The owner likes the manual's depth but wants a short, reader-facing companion, for a reader who already knows the model and wants to run it in jamovi now, written as its own document from the same sources as the manual (the D5d prompt). The decisions, as the prompt gives them:

- **Title:** "raidermetrics Quick Start Guide". Edition as the manual's (`rm-edition`).
- **Contents, in this order, about 45 to 60 PDF pages in all:**
  1. **What raidermetrics is** (1 page): the eleven analyses in a sentence each; how this guide relates to the full manual, with the manual's address (`https://djlacombettu.github.io/raidermetrics/`).
  2. **Installing** (2 to 3 pages): from the jamovi library, side-loading a `.jmo`, updating and removing, finding the Econometrics menu. Chapter 1, condensed, with its screenshots.
  3. **Your first analysis** (about 4 pages): open a bundled data set, run Linear Regression, read Coefficients, tell a footnote from a Notice from a rejection, save. Chapter 2, condensed.
  4. **How every analysis works** (about 2 pages): the options panel, the variable boxes, the Model section, the standard-error choices, missing values, factors' reference levels. Chapter 3's essentials.
  5. **Which analysis?** (1 page): Chapter 25's chooser table.
  6. **The eleven quick starts, two pages each:** page one is the quick start as it is (from `quickstart.yaml`); page two adds two screenshots taken with the chapter's worked-example model: the options panel filled in, and the results with the "read this first" table marked, each with a one-sentence caption and alt text.
  7. **Common tasks** (about 8 pages, one each): marginal effects and how to read them; an interaction or a squared term (the Model Builder); robust or clustered standard errors; probability weights; the margins plot; saving predictions to the spreadsheet; copying the R call from syntax mode. Each a short how-to, pointing to the manual's Part III chapter for depth.
  8. **jamovi's formula syntax** (about 6 to 8 pages): Chapter 23, largely as it is.
  9. **When something goes wrong** (about 2 pages): the dozen or so messages users most often meet (for example rows dropped, perfect prediction, no convergence, a factor with one level, an omitted term, few clusters), each with its wording as jamovi shows it, a one-line fix, and a pointer to the manual's Chapter 24.
  10. **How to cite, and the license** (1 page), from `CITATION.cff` and the License page.
- **Left out:** model equations, assumptions, every-option lists, full message lists, Part III's theory, Appendices B and C. **The guide names no other statistical program anywhere** (the word scan covers all of it), so it needs no trademark notice.
- **Screenshots must be clean:** no scroll bars, no cut-off tables or partial rows at a crop's edge, no tooltips, hover highlights, focus outlines or mouse pointer, and nothing personal (user name, `C:\Users\` path, computer name, e-mail). This applies to every image the guide uses.
- **How to build it:**
  - **One source, no drift.** No fact is written twice: a passage that appears in both documents comes from one file or fragment. The quick starts, the chooser table, the explanations and Chapter 23 are inserted from the files the manual already uses. The condensed Installing, First analysis and How analyses work, and the Common tasks, are written once for the guide; where a sentence would repeat one of the manual's, it comes from a shared fragment rather than a copy. The one-line fixes go in a new short field of `explanations.yaml`, one place per message.
  - **A second Quarto profile** of the same project, rendered by `render.ps1` alongside the manual: the web pages under the same site (`/quick/`), and a PDF named `raidermetrics_quick_start_guide.pdf` through the same tagged Typst route. Both documents pass the same checks: veraPDF UA-1, alt text, links (internal and external), axe, every number computed at build time, the word scan; `check_build.mjs` covers the guide.
  - **Each document points to the other:** the guide's front page and each section link to the manual's chapter; the manual's Preface and Chapter 25 name the guide.
  - **The writing standard (Section 12) applies in full,** at the guide's length.
- **Screenshots, for D6:** existing shots where one shows exactly what a page needs; a new shot defined for the D6 retake where none does, with `rm_shot_pending()` in its place; an audit of every image of both documents for artifacts, fixed now by a tighter crop where a crop can, and listed for D6 otherwise; and a "clean" mode of the screenshot driver, specified here and built and tested in D6, which **retakes every shot of both documents in clean mode** with the 1.5.0 build (Section 15).

### 10.13 MD-24: the guide first; the Reference Manual for the details (the owner, 2026-12-08)

The owner's decisions, as the D5c prompt gives them:

1. **The site's front door is the guide.** The guide is served at the site's root, `https://djlacombettu.github.io/raidermetrics/`, and the Reference Manual at `https://djlacombettu.github.io/raidermetrics/reference/`. Every link that points to the root (the References entry inside jamovi, the README, `CITATION.cff`) then lands on the guide unchanged; every link to the manual's pages (the guide's links, the build check's expectations) moves to `/reference/`. A request for the old `/quick/` address redirects to the root.
2. **The names:** "raidermetrics Quick Start Guide" and "raidermetrics Reference Manual". The Reference Manual's title page, running heads, web title, Preface, its PDF's file name (`raidermetrics_reference_manual.pdf`), and every mention in both documents, the README and the specifications' present-tense text change accordingly; historical records keep their words (rule 3 from 1.1.0).
3. **The guide comes first everywhere:** jamovi's References section, with two entries in `jamovi/00refs.yaml`, "raidermetrics Quick Start Guide (edition 1.5.0)" at the root and "raidermetrics Reference Manual (edition 1.5.0)" at `/reference/`, the guide first, each `*.r.yaml` naming both, `R/00jmv.R` and the `R/*.h.R` regenerated, and the drafted References UI items for D6 updated to the two entries outside the repository; README.md, the guide named first as the place to start and the Reference Manual "for the details"; the GitHub Release (D8), both PDFs, the guide first, with CLAUDE.md's "Publishing" naming both; and each document pointing to the other where it does now, with the new names.
4. **A page in the guide on what the module does not do,** "Limits, and what is out of scope", about one page, after "When something goes wrong": the user-facing limitations and the out-of-scope list of Section 26.11, in the guide's plain style, each with a link to its place in the Reference Manual.
5. **An independent audit of the guide follows this phase (D5e),** then the owner's read (Section 8).

The README's facts of Section 26.11, as the owner planned them, are in both documents from D5c: the limitations and the out-of-scope list written once and rendered in three places; one sentence per Monte Carlo study in Appendix B, its figures read from the committed files at build time; a new appendix on the bundled data sets, every number read from the simulation scripts or the data at build time; and a sentence in the Reference Manual's Preface on how its claims were checked, the owner's to approve. CONVENTIONS.md Section 2, item 3, names the new places.

## 11. D0 result (2026-12-06)

### 11.1 Preflight and branch

- jamovi was not running. The desktop Claude app and one Claude Code session (this one) were the only Claude processes.
- After `git fetch origin`: `main` and `origin/main` at `839aae704cd454be545f0048156693e201c5003b`; `dev-1.4` and `origin/dev-1.4` at `a3f4e3ce1616bfdec682c2939ae3c2ec862bd4a5`; the tree clean.
- `dev-1.5` was created from `main` at `839aae7`, as the prompt said; MD-1 records what that leaves out.

### 11.2 The design sample

Built outside the repository in `jamovi_dev\d0_work\sample\`, with Quarto 1.8.27:
- **The book (HTML):** `book\_book\index.html`, two pages, the Preface and a Binary Regression chapter, rendered in about 6 s. The chapter loads raidermetrics from this repository's checkout, reads `data/sim_binary.omv`, runs `raidermetrics::binreg()`, and shows the Model Fit and Coefficients tables, with the reading's numbers inline and a check chunk that stops the build if they move. It has one Note, one Tip and one Warning, and a placeholder screenshot with four numbered markers and the matching list, all with alt text. Only a light theme is declared, so there is no dark-mode toggle.
- **The PDF:** `pdf\sample.pdf` (3 pages, US Letter), the same two pages through Typst 0.13 as one document, since Quarto 1.8 cannot render a book to Typst. It has the same font files, colors, callouts, markers and tables, through `pdf\_brand.yml` (headings' family and color) and `pdf\rm-header.typ` (the callout colors, the gold rule, the link and code fonts). **It is not tagged** (Section 3.1).
- **What it showed:**
  - Quarto's default callout colors map cleanly onto the settled ones, in SCSS for the web and with a 15-line Typst header for the PDF.
  - The brand file is the only way to set the PDF's title font in Quarto's Typst template. So the manual should keep its colors and type in `_brand.yml`, which Quarto reads for both formats.
  - An SVG overlay draws sharp markers over an untouched PNG in both formats.

### 11.3 The sample's design details, for MD-21

- **Blue `#3E6DA9`:** headings, links, the navigation highlight, the Note callout, the marker discs. Its contrast on white is 5.3:1, which passes WCAG AA for text.
- **Gold `#E6AC40`:** the rule under chapter titles, the Tip callout's border and title band, the markers' ring. It is never used for text: its contrast on white is 2.0:1.
- **Muted red `#A6463F`:** the Warning callout.
- **Type:** Noto Sans for text, Noto Sans Mono for code; inline code in dark blue `#2E5282` (Bootstrap's cosmo theme shows it in purple).
- **Tables:** jamovi-like, with horizontal rules and no striping. On the web, Bootstrap's thin row lines remain between body rows; the PDF has none. D1 can remove them if the owner prefers.

*Note (D1, 2026-12-06):* D1's revised sample removes the web's row lines and applies the owner's four adjustments (Section 13.7).

## 12. The writing standard

The owner's, 2026-12-06 (decision 3 on D0). Every chapter phase follows it.

- **What a statistic shows, and what it does not.** Every interpretive sentence states both. A likelihood-ratio test of the slopes that rejects says that the data are hard to reconcile with slopes that are all zero, not that the model "explains the outcome" (the D0 sample's McFadden R² was 0.061). A coefficient is described as an association ("a one-unit higher x1 is associated with log odds 0.340 higher"), never causally ("raises"), unless a chapter explains the design that would justify a causal reading.
- **No verdicts.** p-values, intervals and fit statistics are described by what they measure, without "significant" as a verdict on importance.
- **The prose:** American English; no superfluous short emphatic sentences; light use of semicolons; plain, direct prose for anyone who downloads the module.
- **Stata and other sources.** Stata is named only in Appendix C, with the trademark notice and the independence statement as CLAUDE.md records them ("Stata in the public text"). No text is copied from Stata's or jamovi's documentation; jamovi's is CC BY-SA 4.0: cite it, and write in the manual's own words.
- **Figures:** every figure has alt text, and every screenshot's markers have a matching list.

### 12.1 Presentation notes

The owner's, 2026-12-06 (on D1). Every chapter phase follows them too.

- **Table headers** stay on one line where they fit.
- **A screenshot and its marker list** stay on the same PDF page.
- **Figure captions** are aligned the same way in both formats.
- **Crops** (the owner, on D2): each shot is cropped at build time to the region the text discusses, for legibility (the shot's `crop` in `shots.yaml`, in the window's CSS pixels; `markers.R` draws only that region). The raw PNG is never edited. A marker outside the crop is a build error to fix in `shots.yaml`, not in the image.
- **Math notation** (the owner, on D2): transpose notation, x⊤β, throughout the manual (Section 10.3).

## 13. D1 result (2026-12-06)

D1 ran from 12:54 PM to 2:01 PM on 2026-12-06. It stopped before its commit (DECISION NEEDED in its report): it reached three choices that a careful reader could have made differently (standing rule 4; Section 13.10), and the math method on the web needs the owner (Section 13.9). *Note (2026-12-06):* the owner settled both and MD-8 (Section 10.2), and D1 was then committed and pushed with the merge.

### 13.1 The merge (MD-1)

- **Preflight:** jamovi closed; one Claude Code session (the others were the desktop app); after `git fetch`, `dev-1.5` and `origin/dev-1.5` at `8b746cb…`, `dev-1.4` at `a3f4e3c…`, `main` at `839aae7…`, the tree clean.
- **The merge:** `git merge --no-ff dev-1.4`, no conflict, commit `a390c57` "Merge dev-1.4 (R9a, R9b documentation) into dev-1.5", with the attribution line. `git diff --name-only main dev-1.5` lists `.Rbuildignore`, `.github/README.md`, CLAUDE.md, MANUAL_SPEC.md, PUBLIC_RELEASE_PLAN.md and `uitest/README.md`. Not pushed (the stop).
- **Found:** `.Rbuildignore` has no line for `PUBLIC_RELEASE_PLAN.md`, which came with `dev-1.4` (R9a). `R CMD build` would include it; the jamovi build does not install it. Outside what D1 may change; for D5 or D6.

### 13.2 The tools (MD-2)

| Tool | Version | Where | Check |
|---|---|---|---|
| Quarto | **1.11.9** (the current stable; 1.12 is a prerelease), Pandoc 3.10.0, Typst **0.15.1**, Dart Sass 1.101.0, Deno 2.9.8 | `jamovi_dev\tools\quarto-1.11.9`, the Windows zip from the quarto-cli releases on GitHub, its SHA-256 equal to the release's checksum file. 1.8.27 stays on PATH, untouched | `quarto check`: R 4.5.3 with knitr found; `quarto-required: "1.11.9"` in `_quarto.yml` and a version check in `render.ps1` pin it |
| Java | Eclipse Temurin JRE **21.0.13.1** (LTS) | `jamovi_dev\tools\temurin-jre-21`, the zip from Adoptium's API, its SHA-256 equal to the published one; on the path only in the commands that need it | `java -version` |
| veraPDF | **1.28.2** | `%LOCALAPPDATA%\quarto\verapdf`, by `quarto install verapdf` (it needs `java` on the path; Quarto does not provide one) | a minimal Typst document with `pdf-standard: ua-1`: PASS; D0's untagged PDF: FAIL |

Nothing needed administrator rights. **Typst under PDF/UA-1** refuses to write a PDF with an equation that has no alt text, and Pandoc's Typst writer gives none: `manual/filters/math-alt.lua` gives each equation its alt text, from `[$...$]{alt="..."}` or, for a bare equation, its TeX source.

### 13.3 The PDF route (MD-3)

On the revised sample (Section 13.7), Quarto 1.11.9:

| Form | Result | veraPDF (direct run, `-f ua1`) |
|---|---|---|
| **Book** (Quarto's Typst book, the orange-book 0.7.1 extension), full table of contents | **Refused by Typst** under UA-1: "invalid document structure, this element's PDF tag would be split up", in orange-book's contents row (`my-outline-row`, a `box` around a `grid`). The skeleton's stubs passed only because they have no sections. The same book with `pdf-standard: 1.7` compiles; veraPDF then reports only the two items UA mode itself writes (the PDF/UA identification schema, clause 5, test 1; `DisplayDocTitle`, clause 7.1, test 10): the structure problem is caught by Typst's own check, not veraPDF's | FAIL (without UA mode) |
| Book, `toc-depth: 1` | Passes | PASS |
| **Single document** (the chapters included into one Typst document) | **Passes,** with the full table of contents | **PASS** |

Orange-book also draws its own design: a serif body and math font (it ignores `mathfont`), boxed chapter headings, shaded part pages, and a blank page before each chapter. The single document keeps the web design (Section 13.7).

**Settled by MD-3's rule** (the first form that passes): **the single-document form.** `render.ps1` writes `_pdf.qmd` (git-ignored) from the book's chapter list in `_quarto.yml` before each PDF render, so the two cannot drift, and renders it through the `pdf` profile (`_quarto-pdf.yml`), with the appendices lettered A to D. **Left for D3:** the four Part titles do not appear in the PDF yet; each chapter's chunk labels must be unique across the whole book, since the PDF is one document. *Note (D3a, 2026-12-06):* the chunk labels are unique (Section 16); the Part titles need `render.ps1`, outside D3a's files (Section 18.3).

### 13.4 The pinned R library (MD-16)

- `manual/00_setup_manual_lib.R` and `manual/r_manual_packages.csv`, in the style of the validation library: **35 packages**, the dependency closure (Depends and Imports) of knitr, rmarkdown, htmlwidgets (which Quarto loads for every HTML render), pkgload, jsonlite and the packages raidermetrics and jmvcore import (R6, rlang, base64enc), less R's base and recommended packages, every version from the Posit Package Manager snapshot of 2026-12-04 (Windows binaries for R 4.5). jmvcore stays the main library's pinned 2.7.35.
- Key versions: knitr 1.52, rmarkdown 2.32, pkgload 1.5.3, jsonlite 2.0.0, htmlwidgets 1.6.4, rlang 1.3.0, yaml 2.3.12.
- Built into `jamovi_dev\tools\r_manual_lib` (or `RM_MANUAL_LIB`) in 32.3 s; the main library unchanged; stderr empty.
- `render.ps1` puts it first on R's path (`R_LIBS`), and `R/setup.R` stops the render if a loaded package of the list comes from elsewhere or at another version, at setup and again when each chapter has been knitted.

### 13.5 Self-hosted assets (MD-18)

- **Fonts:** Noto Sans 2.015 (four faces), Noto Sans Mono 2.014 (two) and Noto Sans Math 3.000, the hinted TTFs from the Noto project's releases on GitHub, with their SIL Open Font License texts (`manual/fonts/`, 4.7 MB). Embedding is allowed (fsType 0); Noto Sans Math has its OpenType MATH table. `_brand.yml` declares them for both formats.
- **Removed:** the cosmo theme's `@import` from Google Fonts (`$web-font-path: false`).
- **The check:** a headless Chrome (the UI suite's `playwright-core`) loaded every page of the rendered web book from a local server (Quarto 1.11's pages load ES modules, which Chrome refuses over `file:`). Skeleton: 30 pages, 720 requests, **0 to another host**, 0 failed. Sample: 2 pages, 53 requests, 0 to another host. One console 404 per run, outside the pages' own requests (the browser's `/favicon.ico`; the book has no favicon). The search library still holds an Algolia URL string, used only when Algolia is configured; no request goes there.
- **The PDF** embeds only Noto Sans (Regular, Bold, Italic), Noto Sans Mono, Noto Sans Math and Quarto's bundled Font Awesome 6 Free (the callout icons). This machine has the whole Noto Sans family installed per-user, and Typst had embedded its SemiBold from there; `render.ps1` sets `TYPST_IGNORE_SYSTEM_FONTS`, so a PDF depends only on the manual's files.
- **Math on the web:** Section 13.9.

### 13.6 The skeleton

`manual/` (62 files, 4.9 MB, nearly all the fonts):
- `_quarto.yml` (the book: 30 files, four parts, four appendices and the License page; HTML and Typst options; `quarto-required: "1.11.9"`; `rm-edition: "1.4.1"`), `_quarto-pdf.yml`, `_brand.yml`;
- `styles/manual.scss`, `styles/rm-header.typ`, `styles/rm-body.typ`; `filters/math-alt.lua`, `filters/markers.lua`;
- `R/setup.R` (the library and edition checks, the package from the checkout with `load_all(export_all = FALSE)`, the commit for the colophon, the bundled `.omv` data), `R/format.R` (numbers and the results table for both formats), `R/markers.R` (the SVG overlay over an untouched PNG, the marker list from the same table, `rm_shot()` from `shots.yaml` and the driver's element boxes);
- `index.qmd` and 29 titled stubs in `chapters/`, each with the outline's planned sections in a comment; `examples/binreg.R`; `shots.yaml` (empty) and `shots.schema.json`; `images/raw/`;
- `messages/generate_catalog.R`, `messages/catalog.json`, `messages/explanations.yaml`;
- `00_setup_manual_lib.R`, `r_manual_packages.csv`, `render.ps1`, `README.md`, `.gitignore`.
- `.Rbuildignore` gains `^manual$`. Not yet confirmed from a `.jmo` built from this checkout (hard rule 7): the probe's builds were made from exports without `manual/`.
- **Renders:** web and PDF in 29.1 s; the PDF (31 pages, tagged) passes UA-1.

**The messages catalog (MD-19).** The generator parses `R/` (67 files, the generated `*.h.R` left out) with R's parser: the raised codes from `rm_reject()` and `rm_note()` calls, the messages from the jamovi layer's `switch()` on a code, `if (<x>$code == "...")` blocks and the package's helper functions they call. **77 rejection and 116 note codes** (D0's counts), plus 5 codes only the layer raises (`aux_error`, `combine_test_rank`, `inflate_separation_split`, `interval_fit`, `pred_test_rank`); `dep_constant` and `dep_not_integer` are raised as both. 7 codes have no message found by these rules, for the explanations to cover by hand (`bad_argument`, the plain estimators' argument check, which jamovi never shows; `base_level_not_found`; `constraint_test_wald_weights`; `term_test_unavailable`; `turning_point_outside`; `turning_point_units_blank`; `var_tests_inflation_only`), and 2 calls pass a code that is not a literal (`R/limreg_checks.R:196`, `R/mnreg_tests.R:29`). `explanations.yaml` has 198 entries, each empty.

### 13.7 The revised design sample

Rendered outside the repository, in `jamovi_dev\d1_work\sample\`, from a copy of the skeleton with the sample's two pages (the Preface and Binary Regression) and one placeholder shot in `shots.yaml`:
- **The owner's four adjustments:** ragged-right text in the PDF (a rule at the start of the body, since Quarto's template sets justified text inside its page function); the numbered blue discs in the PDF's marker list (one Markdown list in a `markers` div for both formats); **one table rule: every results table at its natural width, left-aligned, with three horizontal rules and no lines between body rows**, in both formats (cells do not wrap on the web); the callout icons in the PDF (Quarto's Font Awesome icons kept, in the callout's color).
- **The writing standard:** the two interpretive sentences rewritten (the likelihood-ratio test and McFadden's R²; the coefficient as an association), and the Warning corrected to what probability weights hide.
- **The PDF:** 5 pages, tagged, veraPDF UA-1 PASS.
- **Noto Sans Math:** used in the PDF's equations; on the web, Section 13.9.

### 13.8 The `00refs.yaml` probe (MD-8)

A scratch copy of `HEAD`'s package files (identical to `main`'s), with a top-level `refs:` entry (`rmmanual`, the URL `https://djlacombettu.github.io/raidermetrics/`) attached at the top of `ols.r.yaml` and `binreg.r.yaml`; `prepare()` wrote `R/00jmv.R` and a `refs="rmmanual"` argument in those two `.h.R` files only. Built and installed into 2.7.41 (55 entries) and 28.14 (56), each one more than 1.4.1's (`refs.yaml`); hard rules 2 and 7 held. Driven by the UI runner's own `Jamovi` class, with `shell.openExternal` replaced by a recorder, so no browser opened.

- **Where and whether it shows:** one **References** section at the end of the whole results panel (`jmv-references`), after all analyses, **shown by default** in both series: the app menu's References setting reads Visible (`bottom`; the other value is Hidden). It lists [1] jamovi, [2] R and, when an analysis with `refs:` is in the results, [3] "Lacombe, D. (2026). *raidermetrics user manual*. [Online manual]. Retrieved from https://djlacombettu.github.io/raidermetrics/." Without such an analysis, only [1] and [2]. No mark appears inside the analyses' results.
- **The link:** an `<a target="_blank">` that can be clicked; clicking it calls jamovi's `shell.openExternal` with the URL (the system's browser), in both series; no jamovi window opens.
- **Saved files:** the `.omv` stores the entry in each analysis's saved results and in its results HTML. Saved under 2.7.41 and under 28.14, both files open in 2.7.41 with `main`'s 1.4.1 build without an error or a page error, all three analyses shown from the stored results, the References section still listing the manual. Whether a rerun under 1.4.1 drops the entry was not tried.
- **The UI items,** read, not run: no step or check reads the References section or counts or orders the results panel as a whole; every table, note, Notice, error, image and visibility check reads an analysis's own results frame, which `refs:` does not change. No existing check is expected to change; the new items of Section 7 would add checks for the section.
- **Restored:** `main`'s own 2.7.41 build reinstalled from an export of `main` (`Built` 2026-12-06 19:51:07 UTC, 54 entries); `%APPDATA%\jamovi` restored identical, the modules folder differing only in the build-stamp files; the settings check passed after each install and after the restore.

### 13.9 Math on the web (MD-18, the owner's Noto Sans Math test)

MathJax (and KaTeX) draw math only in their own fonts, so **the web's math renderer cannot use Noto Sans Math.** The browser can: Chrome, Firefox and Safari draw MathML with a font's OpenType MATH table. Two renders of the sample, both with 0 requests to another host:
- **(a) MathML, drawn by the browser in Noto Sans Math** (`html-math-method: mathml`): no script; matches the sans-serif text and the PDF; read by screen readers as it is. The prime in x′β sits high, like an accent. **The skeleton as built.**
- **(b) MathJax 3.2.2, self-hosted** (`tex-svg-full.js`, Apache-2.0, 2.2 MB, from npm with its sha512 checked; `html-math-method: plain` and a local script, which avoids Quarto's CDN polyfill): MathJax's serif TeX font, as MD-18 (a) is written.
For the owner (the report's DECISION NEEDED 2).

### 13.10 Choices a careful reader could have made differently

1. Quarto 1.11.9 as a portable copy in `jamovi_dev\tools`, not installed over the per-user 1.8.27.
2. `rm-edition: "1.4.1"`, the package's version now, not Section 3.3's "1.5.0": with 1.5.0 nothing renders before release step 1, which then changes both together.
3. MathML in Noto Sans Math for the web's equations in the skeleton, not MathJax (Section 13.9).

## 14. D2 result (2026-12-06)

D2 ran from 2:23 PM to 4:06 PM on 2026-12-06; the session was on the console from 2:25 PM, and the jamovi runs ended with "D2 DONE" at 4:05 PM. It stopped before its commit (DECISION NEEDED in its report): it reached more than three choices that a careful reader could have made differently (standing rule 4; Section 14.6), and the notation for x′β is the owner's (Section 14.1).

### 14.1 The math rendering test (Section 10.2, decision 2)

- **The page:** `d2_work\mathtest\index.qmd` (outside the repository), rendered by Quarto 1.11.9 with the skeleton's web settings (MathML, Noto Sans Math, the brand and SCSS): x′β written as `x'\beta` and `x^{\prime}\beta`, and as `x^{\top}\beta`, inline and with a subscript, one display equation of each, and, for comparison only, a prime at base level (`x\prime\beta`).
- **The browsers:** headless Chrome 158.0.8127.108 and Edge 158.0.4370.61, through `playwright-core`, from a local server: 0 requests to another host, Noto Sans Math loaded in both. **Firefox is not installed**, and was not installed. Chrome and Edge give byte-identical screenshots.
- **The prime** (`x'` and `x^{\prime}` both become a prime in a superscript): drawn, but shrunk twice, a glyph already drawn high set at superscript size, 2.4 × 3 CSS pixels at 16 px text, raised to 63% of x's height; in `x_i'\beta` it nearly touches the subscript. Readable when enlarged, not cleanly at normal size.
- **The transpose** (`x^{\top}`): 7.7 × 7 pixels, clear and correctly placed, inline and in the display.
- **The base-level prime** (`x\prime\beta`) draws a full-size prime like the text's x′β, but after a subscript it sits after the i.
- **The images:** `d2_work\mathtest_shots\chrome_page.png` and `msedge_page.png`, and `chrome_block1.png` to `block6.png` (each paragraph and display at 4×); the measurements in `math_test.json`.

### 14.2 The driver

`uitest/manual_shots.mjs` reuses `lib/jamovi.mjs` and `lib/session.mjs` unchanged; `run.mjs`, `lib/`, the item files and `expected.R` did not change.
- **For each shot:** the session check; the Recent list emptied; a fresh launch; the data set opened from the Data Library; the steps; the sections expanded; the results and every plot settled; the option guard (every radio button, checkbox, text box and select box a step set still shows its value); the scrolls; the mouse moved to the window's corner; the page's own scroll checked against its place at launch; the results checked for an error; each marked element's box read; each marker's position (the anchor and offset of `markers.R`) required inside the window; then the PNG, the boxes file, and a text scan of the window title and every frame for the user name, the computer name, a user-folder path and an e-mail address.
- **The step vocabulary:** the item files' (`analysis`, `assign`, `assign_from`, `interaction`, `square`, `transform`, `radio`, `checkbox`, `text`, `select`, `expand`, `syntax_mode`, `compute`, `filter`, `open_data`, `resize_image`), paced as `run.mjs` paces them; and the driver's own steps that leave a view, menu, dialog or editor open (`view`, `open_menu`, `modules`, `file_library`, `hide_panel`, `app_menu`, `compute_open`, `transform_open`, `filter_open`, `select_column`).
- **The selectors:** `box:`, `section:`, `control:`, `field:`, `radio:`, `panel:`, `panel-text:` (the options panel); `table:`, `image:`, `note:`, `notice`, `results:`, `results-text:` (the results); `main:`, `main-text:`, `main-has:` (the main window). The box is Playwright's `boundingBox()`, in the main window's CSS pixels.
- **A failed shot** is retried once from a fresh launch, its screenshot kept in the log folder; a second failure is recorded and the run goes on.
- **Developed** on four trial runs (5, 15, 16 and 9 shots, 2:41 PM to 3:15 PM), the five kinds of the prompt first (an empty panel, a panel with options set, a results table, a plot, a menu and a dialog), each image opened with its boxes and markers drawn over it.
- **Found while developing:**
  - R's YAML reader reads a bare `y` as TRUE (YAML 1.1), so `shots.yaml` quotes it;
  - the file menu's Recent list names files outside the bundled data sets;
  - a margins plot needs a variable in its Horizontal axis box;
  - a keyboard resize scrolls the whole page;
  - the Compute editor's **fx** button has no name or label;
  - the Save columns are named `Predicted values (y)` and `Residuals (y)`.

### 14.3 The run

| Run | Times | Shots | Result |
|---|---|---|---|
| 1 | 3:16 PM to 3:48 PM | all 70 | 59 taken; 11 failed twice, every one a layout fault (a marked element below the visible part of the panel or results, or a scroll target not found); 2 duplicate pairs |
| 2 | 3:50 PM to 3:55 PM | 13 | 13 taken: the 11, redesigned, and the second of each duplicate pair |
| 3 | 4:00 PM to 4:02 PM | 4 | 4 taken (from the review: a scroll past a Notice, a marker on the arrow it marks, a table out of view, a duplicate that run 2 created) |
| 4, 5 | 4:03 PM, 4:04 PM | 1 each | `first-footnote-notice`, its results scrolled to the top, then to the Notice |

- **In all:** 70 shots, every PNG 1600 × 1000 (the 1280 × 800 window at display scale 1.25), **70 distinct SHA-256 values**, 15 shots retaken; 0 privacy hits in every run, 0 helper gaps, 0 page errors.
- **The check with the build's helper:** `markers.R`'s `rm_marker_positions()` places all 151 markers of the 70 shots from their boxes files, each inside the image.
- **The list of all 70,** with each one's path, size, hash and status, is in D2's report.

### 14.4 The checks (Part 4)

- **Every image opened,** as its preview: the PNG at its own size with each marked element's box outlined and each numbered marker drawn where `markers.R` puts it, rendered in headless Chrome outside the repository.
- **The review changed:**
  - markers moved off the text, controls or arrows they covered;
  - the alt text or caption of 14 shots corrected to what the image shows (for example `poissonreg-zi`, whose Zero Inflation table compares the model with and without zero inflation, and `terms-units-check`, whose table refits the model with y divided by 100);
  - 4 shots retaken, in six takes (runs 3 to 5).
- **Nothing covers the results:** no tooltip, menu or dialog that a shot does not mean to show, and no error in any results.
- **What jamovi itself cuts:** in `ordreg-vary` the generalized model's Coefficients table is wider than the results pane, so its last column is cut off at the pane's edge (the alt text says so). In the Poisson and Negative Binomial shots the Outcome Summary's last column is cut the same way.
- **Privacy:**
  - the text scan found none of the values in any run;
  - by eye, no image shows the user name, a `C:\Users\` path, the computer name, an e-mail address or a file outside the bundled data sets;
  - the one file menu shot shows an empty Recent list, and the window titles name only bundled data sets, "Untitled" or the plot's data set.

### 14.5 The session and the restore

- **The session:** `hold_awake.ps1` logged session 1 from 2:25 PM. The `tscon` move was confirmed at 2:25:50 PM, and every one of the 1,194 rows from then to the stop at 4:05:44 PM shows Console, Active, `Default`, LogonUI `False`; the largest gap between rows was 6 s. The driver's own session helper reported no gap over 2 s in any run.
- **jamovi:** 2.7.41 only, with `main`'s 1.4.1 build as installed at D1 (`Built` 2026-12-06 19:51:07 UTC); no build or install in D2.
- **The restore:** `%APPDATA%\jamovi` restored identical to the snapshot of 2:25 PM (1,579 files, `modulesChanged` empty), `settings.json` with it; the settings check passed before the first launch and after the restore.

### 14.6 Choices a careful reader could have made differently

1. **The Recent list emptied for the run** in `settings.json` before each launch, then restored with the folder, rather than cropping the file menu shot or hiding the list in the page.
2. **Shots that show less than the outline names:**
   - `ols-diagnostics` shows the residuals-versus-fitted plot and the Breusch–Pagan test, with the Q-Q plot ticked but below the view;
   - `formula-transform` shows the Transform editor with the transform at None, no transform created;
   - `poissonreg-results` shows the Goodness of Fit and Incidence-Rate Ratios tables, not the coefficients;
   - `ols-panel` shows the boxes and the outcome's transformation, the standard errors being in `ols-clustered` and `se-choices`;
   - the Binary, Ordered, Multinomial and Fractional panel shots are scrolled to the event level, base outcome, link and standard errors, below the variable boxes.
3. **The check of every PNG through its preview,** the PNG with boxes and markers drawn over it, rather than the bare PNG.
4. **A table cut off by the results pane** (`ordreg-vary`) kept as jamovi shows it, with the alt text saying so, rather than hiding the options panel.

**Also for the owner:** `uitest/README.md`'s table of files does not name `manual_shots.mjs`. Rule 15 from 1.1.0 asks for it, and D2's prompt allowed no other change in `uitest/`.

*Note (the owner, 2026-12-06):* choices 1 to 3 accepted; choice 4 redirected to the retake list (Section 15); the notation is x⊤β; `uitest/README.md` gained its line in D2's commit (Section 10.3).

## 15. The retake list

*Done (D3e, 2026-12-07):* every shot, retake, caption fix, quick start and on-screen check below was taken or carried out in D3e (Section 22). Three on-screen checks were contradicted and one was not checkable; they are listed for D3g in Section 22.7 and marked below.

Started 2026-12-06 (the owner, on D2; Section 10.3). Shots to retake in **one retake run after the chapter phases** (D3a to D3d), with `uitest/manual_shots.mjs` and the session rules of D2. Each chapter phase adds the shots its text needs changed, with the reason, and changes `shots.yaml` only when the run is made, so that `shots.yaml` and the committed PNGs keep matching until then.

**The rule for a table cut off by the window:** the shot is retaken with jamovi's options panel hidden (the driver's `hide_panel` step), so that the results use the full width. Where the shot's panel markers are needed, the panel view is kept as a second shot, with its own id; the outline's count of shots grows by those.

| Shot | Added by | Reason | Retake |
|---|---|---|---|
| `ordreg-vary` | D2 (the owner) | The generalized model's Coefficients table is wider than the results pane; its last column is cut off | The table with the panel hidden; the panel view with the Vary across thresholds box kept as a second shot |
| `poissonreg-panel` | D2 (the owner) | The Outcome Summary's last column ("Count per unit of months_observed") is cut off at the pane's edge | The results with the panel hidden; the panel view with the dependent and exposure boxes kept as a second shot |
| `nbreg-panel` | D2 (the owner) | The same, for Negative Binomial Regression | The same |
| `ols-diagnostics` | D3a | Chapter 4 describes the normal Q-Q plot, which is ticked but below the view (D2's choice 2). Cropped to the window below the ribbon, the shot spans the panel and the results, and the Heteroskedasticity Tests table and its footnotes are too small to read at the text width | Two shots: the Diagnostics section with the Breusch–Pagan test ticked (the panel view, cropped to the panel); and, with the panel hidden, the residuals-versus-fitted plot, the Heteroskedasticity Tests table and the Normal Q-Q plot |
| `ols-clustered` | D3a | The panel's **Clustered (CR1)** choice and the Coefficients footnote it discusses are in one window-wide shot, and the footnote is too small to read at the text width | Two shots: the Standard Errors choices (the panel view); and, with the panel hidden, the Model Fit table with its Clusters column and the Coefficients table with the CR1 footnote |
| `binreg-classification` | D3a | Window-wide, as `ols-clustered`: the Classification Table and Classification Statistics are small at the text width | Two shots: the Classification section with **Classification table**, **Cutoff** and **Area under the ROC curve (AUC)** (the panel view); and, with the panel hidden, both classification tables |
| `ols-panel` | D3a | Chapter 4 describes the standard errors, the confidence interval and the residual plot from `ols-clustered`, which shows them only in part beside the results | With the panel view scrolled to Standard Errors, Confidence interval, Confidence level and Residuals vs fitted plot, the sections closed below them; the present view (boxes, outcome transformation, Model section) kept |

**New shots for the retake run** (the D3a revision, MD-22). Each chapter that needs a shot not yet taken shows a "Screenshot to come" Note in its place (`rm_shot_pending()`, in `R/markers.R`), and the render stops once `shots.yaml` has the shot, so that the chapter then calls `rm_shot()`. Each is taken with the chapter's own worked-example model, so that the numbers on screen match the text.

| Shot | Added by | For | What it must show |
|---|---|---|---|
| `ols-marginal` | D3a revision | Chapter 4, Marginal Effects | Simulated OLS data, `y` on `x1`, `x2`, `f1`, every other option at its default; the **Marginal Effects** section open, **Average marginal effects** ticked, the Average Marginal Effects table in the results. Markers: the section's title bar; the effect types (the first checkbox); the **Focal variable** and **Moderator** boxes; the **Elasticities** checkboxes |
| `binreg-marginal` | D3a revision | Chapter 5, Marginal Effects | Simulated binary data, `ybin_f` on `x1`, `x2`, `f1`, logit, every other option at its default (Average marginal effects is ticked by default); the **Marginal Effects** section open and the Average Marginal Effects table in the results. Markers as for `ols-marginal` |
| `ols-margins-plot` | D3a revision | Chapter 4, Plots | Simulated OLS data, `y` on `x1`, `x2`, `f1`; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**; the Margins Plot in the results. Markers: the **Margins plot** checkbox; the plot |
| `ordreg-marginal` | D3b | Chapter 6, Marginal Effects | Simulated ordinal data, `y_ord_f` on `x1`, `x2`, `f1`, logit, every other option at its default (Average marginal effects is ticked by default); the **Marginal Effects** section open and the Average Marginal Effects table, one row per term and category, in the results. Markers as for `ols-marginal` |
| `ordreg-margins-plot` | D3b | Chapter 6, Plots | The same model; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**; the Margins Plot, one curve per category of `y_ord_f`. Markers: the **Margins plot** checkbox; the plot |
| `mnreg-marginal` | D3b | Chapter 7, Marginal Effects | Simulated multinomial data, `mode` on `x1`, `x2`, `f1`, logit, base outcome at its default (Car), every other option at its default; the **Marginal Effects** section open and the Average Marginal Effects table. Markers as for `ols-marginal` |
| `mnreg-margins-plot` | D3b | Chapter 7, Plots | The same model; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**; the Margins Plot, one curve per category of `mode`. Markers: the checkbox; the plot |
| `fracreg-marginal` | D3b | Chapter 8, Marginal Effects | Simulated stock shares, `stock_share` on `x1`, `x2`, `f1`, logit, robust SEs (the default), every other option at its default; the **Marginal Effects** section open and the Average Marginal Effects table. Markers as for `ols-marginal` |
| `poissonreg-marginal` | D3b | Chapter 9, Marginal Effects | Simulated late payments, `late_payments` on `x1`, `x2`, `f1`, exposure `months_observed`, robust SEs, every other option at its default; the **Marginal Effects** section open and the Average Marginal Effects table. Markers as for `ols-marginal` |
| `poissonreg-margins-plot` | D3b | Chapter 9, Plots | The same model; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**; the Margins Plot. Markers: the checkbox; the plot |
| `nbreg-marginal` | D3b | Chapter 10, Marginal Effects | Simulated late payments, `late_payments` on `x1`, `x2`, `f1`, exposure `months_observed`, model-based SEs (the default), every other option at its default; the **Marginal Effects** section open and the Average Marginal Effects table. Markers as for `ols-marginal` |
| `nbreg-margins-plot` | D3b | Chapter 10, Plots | The same model; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**; the Margins Plot. Markers: the checkbox; the plot |
| `nbreg-counts-plot` | D3b | Chapter 10, Plots | The same model; **Plots** open, **Observed and predicted counts** ticked; the Observed and Predicted Counts plot. Markers: the checkbox; the plot |
| `nbreg-zi` | D3b | Chapter 10, Zero Inflation | `late_payments_zi` on `x1`, `x2`, `f1`, exposure `months_observed`, model-based SEs; **Zero Inflation** open, **Zero-inflated model** ticked, `x2` in **Inflation covariates**, `f1` in **Inflation factors**; the Zero Inflation and Dispersion tables in the results. Markers: **Zero-inflated model**; the inflation boxes; the Zero Inflation table. Taken in two shots under the legibility rule if the tables are small at the text width |
| `nbreg-ziscore` | D3b | Chapter 10, Zero Inflation | It replaces `nbreg-score-test`, which was taken with no inflation predictors, a specification no committed reference covers. `late_payments_zi` on `x1`, `x2`, `f1`, exposure `months_observed`, model-based SEs; **Zero Inflation** open, **Zero-inflated model** unticked, **Score test for zero inflation** ticked, `x1`, `x2` and `w` in **Inflation covariates**, `f1` in **Inflation factors**; the Score Test for Zero Inflation table. Markers: the option; the table |
| `tobitreg-marginal` | D3c | Chapter 11, Marginal Effects | Simulated 401(k) contributions, `contrib_pct` on `x1`, `x2`, `f1`, **Lower limit** 0 and **Upper limit** 15, model-based SEs (the default); the **Marginal Effects** section open, **Observed mean, E(y)** ticked, and the Marginal Effects on the Observed Mean table in the results. Markers: the section's title bar; the four statistics; **Evaluated**; the **Focal variable** and **Moderator** boxes; the **Elasticities** checkboxes. (`tobitreg-me-compare` shows the section but marks only it and the comparison table) |
| `tobitreg-margins-plot` | D3c | Chapter 11, Plots | The same model; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**, **Statistic** set to **Observed mean**; the Margins Plot. Markers: the checkbox; **Statistic**; the plot |
| `truncatedreg-marginal` | D3c | Chapter 12, Marginal Effects | Simulated advisory clients, `assets_k` on `x1`, `x2`, `f1`, **Lower truncation limit** 250, model-based SEs; the **Marginal Effects** section open, **Mean in the truncated population, E(y \| a < y < b)** ticked, and its table in the results. Markers as for `tobitreg-marginal`, with the three statistics |
| `truncatedreg-margins-plot` | D3c | Chapter 12, Plots | The same model; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**, **Statistic** set to **Mean in the truncated population**; the Margins Plot. Markers: the checkbox; **Statistic**; the plot |
| `intreg-marginal` | D3c | Chapter 13, Marginal Effects | Simulated 401(k) contributions, `contrib_lo` and `contrib_hi` on `x1`, `x2`, `f1`, model-based SEs; the **Marginal Effects** section open, **Lower limit** 0 and **Upper limit** 15 ticked under **Limits for the other effects**, **Observed mean, E(y)** ticked, and its table in the results. Markers: the section's title bar; the limits; the four statistics; **Evaluated**; the **Focal variable** and **Moderator** boxes; the **Elasticities** checkboxes |
| `intreg-margins-plot` | D3c | Chapter 13, Plots | The same model with the limits 0 and 15; **Plots** open, **Margins plot** ticked, `x1` in **Horizontal axis**, **Statistic** set to **Observed mean**; the Margins Plot. Markers: the checkbox; **Statistic**; the plot |
| `panelreg-marginal` | D3c | Chapter 14, Marginal Effects | Simulated household panel, `savings_pct` on `income_k`, `debt_ratio`, `educ_yrs`, `employment`, `region`, unit `household`, time `year`, fixed effects and cluster-robust SEs (the defaults); the **Marginal Effects** section open, **Average marginal effects** ticked, and the Average Marginal Effects table in the results. Markers as for `ols-marginal` |
| `panelreg-margins-plot` | D3c | Chapter 14, Plots | The same model; **Plots** open, **Margins plot** ticked, `income_k` in **Horizontal axis**; the Margins Plot. Markers: the checkbox; the plot |
| `<analysis>-marginal` and a margins-plot shot | D3a revision, for D3b to D3d | each analysis chapter (Section 16) | As above, with each chapter's own model; Fractional Regression's `fracreg-margins-plot` already exists. *Done (D3c):* every analysis chapter has its two rows here |

**Retakes of existing shots** (D3b), under the legibility rule of D3a's choice 8:

| Shot | Added by | Reason | Retake |
|---|---|---|---|
| `fracreg-results` | D3b | The Coefficients table starts at the window's bottom edge, so only its header shows, though the shot's caption and second marker name it | With the results scrolled to the Outcome Summary, so that the Outcome Summary and the Coefficients table both show; the markers as now |
| `poissonreg-zi` | D3b | Window-wide, as `ols-clustered`: the Zero Inflation table and the inflation boxes are small at the text width | Two shots: the **Zero Inflation** section with its boxes (the panel view); and, with the panel hidden, the Zero Inflation table and the Coefficients table with its Equation column |
| `nbreg-score-test` | D3b | Taken with no inflation predictors; replaced by `nbreg-ziscore` (above) | Drop it from `shots.yaml` at the retake run, or keep it unused for Part III |
| `panelreg-spec-tests` | D3c | Its markers are in both panes, so its crop spans the Model options and the Specification Tests table, 1,180 px wide, and the table and its footnotes are small at the text width | Two shots: the Model options with **Random effects (GLS)** and **Hausman test** ticked (the panel view); and, with the panel hidden, the Specification Tests table with its footnotes |

**Retakes for legibility** (D3d), under the same rule. D2 took every Part III shot window-wide, the panel beside the results, and a crop that holds all of a shot's markers is 1,180 to 1,245 px wide for seven of them, so their tables are small at the text width. Each is used as it is until the retake run. D3d keeps the crops of about 1,000 to 1,050 px (`terms-units-check`, `diagnostics-section`), as D3c kept 950 to 990, and the plots' crops (`plots-effect`, 1,175 px, as `plots-margins` in Chapter 5), whose plot is large:

| Shot | Added by | Crop width | Retake |
|---|---|---|---|
| `terms-interaction` | D3d | 1,245 | Two shots: the Model section with the interaction in Model Terms (the panel view); and, with the panel hidden, the Coefficients table with its two product rows |
| `terms-square` | D3d | 1,215 | The same, with x2² in Model Terms and its row |
| `terms-transformations` | D3d | 1,195 | The same, with the Transformations list (x1 at IHS) and the asinh(x1) row |
| `margins-section` | D3d | 1,205 | The Marginal Effects section (the panel view); and, with the panel hidden, the Average Marginal Effects table |
| `margins-conditional` | D3d | 1,210 | The conditional-effects controls with the typed values (the panel view); and, with the panel hidden, the Conditional Marginal Effects table |
| `margins-elasticities` | D3d | 1,235 | The Elasticities checkboxes (the panel view); and, with the panel hidden, the Average Elasticities table |
| `se-choices` | D3d | 1,180 | The Standard Errors choices (the panel view); and, with the panel hidden, the Coefficients table with its HC3 footnote |

**The quick starts in jamovi** (the owner, 2026-12-07, on D3d). The retake run also carries out each analysis's quick start: the driver follows its minimum steps (`manual/quickstart.yaml`: the menu path and the boxes to fill) in jamovi 2.7.41 and confirms that the results appear (the tables the quick start names, with no error), so that each quick start is shown to work as written.

**On-screen checks for the retake run** (D3d). Facts the text states that only jamovi can confirm; the text follows the best source until the run confirms or corrects them:
- **Chapter 15:** a term is removed by selecting it in Model Terms and moving it with the arrow, which points back toward Predictors while a term is selected; a square is added with the upper arrow button as well as with **Main Effects** in the lower button's menu (the shared entry `model-section` names only the menu); the power box keeps its value after a square is added.
- **Chapter 19:** a selected plot is resized by dragging its bottom-right corner (Ctrl and the arrow keys are checked by the UI suite's `resize_image`).
- **Chapter 21:** the new window's data set can be exported from its own main menu.
- **Chapter 22:** syntax mode is under **Results** in the application menu, opened with the three vertical dots at the top right (the `syntax-menu` image shows the menu open at the right, with **Syntax mode** under Results; README.md agrees); the R call above the results can be selected and copied. *D3e: the menu confirmed; "selected" contradicted, moved to D3g (Section 22.7, item 3).*
- **Chapter 23**, from jamovi's documentation (pages read 2026-12-07): every function the chapter names exists in jamovi 2.7.41's **fx** list with the arguments shown (ABS, EXP, LN, LOG10, SQRT; MEAN, SUM, MIN, MAX, STDEV, VAR, Z, SCALE, RANK, ROUND, FLOOR, CEILING, BOXCOX, ABSZ, IQR; VMEAN, VSUM, VMIN, VMAX, VSTDEV, VVAR, VMED, VMODE, VN, VSE, VMAD, VMADR; IF, IFMISSING, NOT; CONTAINS, SPLIT, TEXT, VALUE; DATEVALUE, DATE; HLOOKUP, MATCH; COUNT, FILTER, INT, OFFSET, ROW, SAMPLE, VROWS; NORM, UNIF, BETA, GAMMA); `VMEAN(income_k, group_by = household)` gives the household's mean; `RANK()` ranks from the smallest value up (the percentile-rank recipe assumes it); `VSTDEV` and `Z` use the sample standard deviation; several active filters keep only the rows that pass all of them; excluded rows are greyed out (the `formula-filter` image shows it); the **Transform** button with several columns selected makes one transformed variable per column; the transform menu's **Create New Transform…**; the comparison operator `==` and the lower-case `and` and `or`. *D3e: IFMISSING and the table's groups contradicted, and several filters not checkable, moved to D3g (Section 22.7, items 1, 2 and 4); the rest confirmed.*

**Caption fixes for the retake run** (D3a). `shots.yaml` changes only with the run, so these wait for it:
- `first-library`'s caption has the menu glyph ☰, which Noto Sans does not have, so Typst refuses the PDF under UA-1. Chapter 2 passes its own caption to `rm_shot()` ("main menu > **Open** > **Data Library**"); the retake run writes it into `shots.yaml`.
- `syntax-menu`'s caption reads "Syntax mode, in jamovi's **☰** menu (top left)". The glyph has the same problem, and the fact needs checking at the retake: README.md places syntax mode in the application menu at the top right of the window (the three vertical dots). For D3d. *Done (D3d):* the image shows the application menu open at the right, with **Syntax mode** under Results, so Chapter 22 passes its own caption to `rm_shot()` ("Syntax mode, under Results in jamovi's application menu, opened at the top right of the window."); the retake run writes it into `shots.yaml`, and confirms the button (the on-screen checks above).
- `fracreg-margins-plot`'s alt text (D2) calls the curve "S-shaped"; it rises, grows steeper and is nearly straight at the right, its bend at a mean of 0.5 barely visible. Chapter 8 passes its own alt text to `rm_shot()`; the retake run writes it into `shots.yaml` (D3b).
- `plots-margins`'s alt text (the D3a revision) calls the curve "S-shaped", but the image shows only its lower, convex part: a curve that rises and grows steeper from left to right. Chapter 5 passes its own alt text to `rm_shot()` ("… a rising curve that grows steeper from left to right, with a shaded confidence band that widens toward the right"); the retake run writes it into `shots.yaml`. Chapter 19 should use the same text.

**For the 1.5.0 retake (D3g, 2026-12-07).** Added from the audit (Section 23) and its fixes (Section 24); none needs a separate console run:

- **Twelve widened results shots** (the owner's decision, Section 10.10, and D3f's measurement, Section 23.3): with the panel hidden and the results widened, a second shot of the table or plot for `ols-marginal`, `binreg-marginal`, `mnreg-marginal`, `fracreg-marginal`, `poissonreg-marginal`, `nbreg-marginal`, `tobitreg-marginal`, `truncatedreg-marginal`, `intreg-marginal` and `panelreg-marginal`, and for `ordreg-margins-plot` and `mnreg-margins-plot` (whose legends are illegible in the PDF). `ordreg-marginal` already has `ordreg-marginal-results`.
- **Shots that need a new image:** `ordreg-marginal-results` scrolled so that both footnotes show (S4-09); `nbreg-summary` scrolled to the Outcome Summary so that the whole Coefficients table fits (S4-10); `nbreg-zi-results` scrolled to the Zero Inflation table, or shortened to it and the Overdispersion Test (S4-11); `margins-conditional` with **Differences between them** ticked and `diagnostics-section` with **Area under the ROC curve, with SE** ticked, as their examples (S4-04; their captions then lose the sentence D3g added); `poissonreg-zi` with a third marker on the Inflation factors box, whose element box the present JSON lacks (S3-56).
- **Marker positions,** outside D3g's allowed fields: `first-spreadsheet` markers 1 and 2 (S4-02), `plots-resize` (S4-15), `tobitreg-panel`, `intreg-panel-bounds`, `intreg-panel-brackets`, `formula-filter` and `formula-functions` (S4-21), and the markers that touch their labels (S5-04, with the owner's decision).
- **On-screen checks:** whether a variable in Probability Weights can also be a covariate (S3-06, C-14); a column function written inside a filter (`income_k > VMEAN(income_k)`), which 2.7.41's code accepts though jamovi's current Filtering Data page says it cannot be used directly, and jamovi's refusal of a filter that refers to a computed variable using one, with its message (S1-28, K-2; Section 24.9); a factor's power box, and what a factor at power 2 gives (S4-20, L2-12); several active filters keep only the rows that pass all of them (Section 22.7, item 4).

**For the 1.5.0 retake (D5a, 2026-12-07).** Shots whose 1.4.1 images show a text or a table that D5a changed (MODULE_1_5_0_SPEC.md Section 2); the full retake with the 1.5.0 build (Section 8's note) compares every shot anyway, and these are the ones expected to differ:

- **`ols-panel`:** Linear Regression's weights box is now labeled **Probability Weights (HC1 and Clustered SEs only)** (W12). Its marker's selector in `shots.yaml`, `box:Probability Weights (Robust and Clustered SEs only)`, must change to the new label in the retake, since the driver finds the box by its label; the committed JSON's box keeps the old name until then.

  *Note (D6b, 2026-12-10):* the label named here is D5a's. The label is now **Probability Weights (HC1 or CR1 only)** (W12), and the other ten analyses' weights boxes were relabeled too (W40, W41); the shots were retaken with them (Section 31).
- **`ols-marginal` and `panelreg-marginal`,** and their widened results shots: the Average Marginal Effects table gains its standard-error and "effects" footnotes (W25, W25a).
- **`se-choices-results`:** if the view shows a marginal-effects table of Linear Regression, its new footnotes.
- **`margins-conditional` and `margins-conditional-results`:** the Conditional Marginal Effects table gains its standard-error footnote as its first footnote (S1-02).
- **`mnreg-coefs`:** the Coefficients table's base-outcome footnote (W8).
- **`poissonreg-results`:** the Goodness of Fit footnote (W6), where the view shows it.
- **`nbreg-ziscore`:** the Score Test for Zero Inflation's footnote (W5).
- **`diagnostics-section`:** the link test's footnote (W7), where the view shows it.
- **`plots-effect`:** the effect plot's Notice (W21), where the view shows it.
- **`ordreg-vary` and `ordreg-vary-results`:** the Odds Ratios footnote with a varying term (W15), where the view shows it.
- **`panelreg-estimator`:** the Model Fit and first-differences footnotes with time effects (W22, W23), where the view shows them.
- **An on-screen check:** a factor at power 2 now stops with its own message (W34), replacing the check of what it gives (S4-20, above).

**For the 1.5.0 retake (D5d, 2026-12-08): the Quick Start Guide and the clean standard** (MD-23, Section 10.12).

**Shots for the Quick Start Guide.** The guide uses 35 shots of `shots.yaml` (Section 4.6) and nine new ones, which its pages show as "Screenshot to come" Notes (`rm_shot_pending()`, through `quick/guide.yaml`'s `pending` list) until D6 takes them. Each analysis's second page needs the options panel filled in, with the worked example of its chapter, and the results with the table to read first marked. For four analyses the panel shot of the manual already shows the variable boxes filled in (`poissonreg-panel`, `nbreg-panel`, `intreg-panel-bounds`, `panelreg-panel`); the other seven are scrolled to the analysis's own options and do not, so each gets a `-panel-filled` shot. Nine results shots of the manual already mark the table to read first (`ols-results`, `ordreg-marginal-results`, `mnreg-ame`, `poissonreg-results`, `nbreg-dispersion`, `tobitreg-results`, `truncatedreg-results`, `intreg-results`, `panelreg-results`); Binary and Fractional Regression's table to read first is the Average Marginal Effects table, which no shot marks in the results, so each gets a `-marginal-results` shot, which D3g's widened results shots for `binreg-marginal` and `fracreg-marginal` (above) become, serving both documents.

- **Schema:** `shots.schema.json` allows a shot's `chapter` only under `chapters/`; D6 widens its pattern to `^(chapters|quick)/.+\.qmd$` for the seven `-panel-filled` shots, whose chapter is the guide's page. `rm_shot()` does not read the field.
- **When a shot is taken,** D6 removes its id from `quick/guide.yaml`'s `pending` list (the render stops otherwise), and checks its alt text against the image.

The new entries, ready for `shots.yaml` (D6 sets each `crop` from the image, as described, and keeps every marker at least 27 px inside it):

```yaml
  - id: ols-panel-filled
    chapter: quick/05-ols.qmd
    data: sim_ols
    analysis: ols
    steps:
      - analysis: Linear Regression (Robust SE)
      - assign: {Dependent Variable: [y], Covariates: [x1, x2], Factors: [f1]}
    # crop: the options panel from its title bar down to the last whole box above the window's edge (x 10, width about 573)
    caption: "Linear Regression's options panel, with the worked example's variables in their boxes."
    alt: "The top of the Linear Regression options panel: the list of variables at the left, y in Dependent Variable, x1 and x2 in Covariates, and f1 in Factors, with the empty Cluster Variable and Probability Weights boxes below."
    markers:
      - {selector: "box:Dependent Variable", anchor: right, dx: -24, label: "The outcome."}
      - {selector: "box:Covariates", anchor: right, dx: -24, label: "The numeric predictors."}
      - {selector: "box:Factors", anchor: right, dx: -24, label: "The categorical predictors."}
  # binreg-panel-filled, ordreg-panel-filled, mnreg-panel-filled: the same, with
  #   Binary Regression (Logit/Probit), ybin_f, quick/06-binreg.qmd, sim_binary;
  #   Ordered Regression (Logit/Probit), y_ord_f, quick/07-ordreg.qmd, sim_ordinal;
  #   Multinomial Regression (Logit/Probit), mode, quick/08-mnreg.qmd, sim_multinomial;
  #   each with x1 and x2 in Covariates and f1 in Factors, and its own caption and alt.
  # fracreg-panel-filled: Fractional Regression (Logit/Probit), sim_fractional,
  #   quick/09-fracreg.qmd, assign {Dependent Variable (between 0 and 1): [stock_share], ...},
  #   its first marker on box:Dependent Variable (between 0 and 1).
  - id: tobitreg-panel-filled
    chapter: quick/12-tobitreg.qmd
    data: sim_tobit
    analysis: tobitreg
    steps:
      - analysis: Tobit Regression
      - assign: {Dependent Variable: [contrib_pct], Covariates: [x1, x2], Factors: [f1]}
      - checkbox: {Upper limit: true}
      - text: {Upper value: 15}
    # crop: as ols-panel-filled; the panel scrolled to its top
    caption: "Tobit Regression's options panel, with the worked example's variables in their boxes."
    alt: "The top of the Tobit Regression options panel: contrib_pct in Dependent Variable, x1 and x2 in Covariates, and f1 in Factors; the limits are further down the panel."
    markers: (as ols-panel-filled)
  # truncatedreg-panel-filled: Truncated Regression, sim_truncated, quick/13-truncatedreg.qmd,
  #   assign {Dependent Variable: [assets_k], Covariates: [x1, x2], Factors: [f1]},
  #   then text {Lower value: 250}; markers as ols-panel-filled.
  - id: binreg-marginal-results
    chapter: chapters/05-binreg.qmd
    data: sim_binary
    analysis: binreg
    steps:
      - analysis: Binary Regression (Logit/Probit)
      - assign: {Dependent Variable: [ybin_f], Covariates: [x1, x2], Factors: [f1]}
      - expand: Marginal Effects
      - hide_panel: true
      - widen_results: true
    scroll:
      - {pane: results, to: "table:ame", offset: 10}
    # crop: the Average Marginal Effects table with all its footnotes, nothing cut at an edge
    caption: "The Average Marginal Effects table, the table to read first."
    alt: "Binary Regression results with the options panel hidden and the results widened, scrolled to the Average Marginal Effects table: one row for each of x1, x2 and the two levels of f1, with the effect on the probability of the event, its SE, z, p and confidence interval, and the table's footnotes."
    markers:
      - {selector: "table:ame", anchor: top-right, dx: -30, dy: 20, label: "The Average Marginal Effects table: each predictor's association with the probability of the event."}
      - {selector: "note:ame", anchor: right, dx: -30, label: "Its footnotes: the standard errors and how the effects were computed."}
  # fracreg-marginal-results: the same, with Fractional Regression (Logit/Probit),
  #   sim_fractional, stock_share, chapters/08-fracreg.qmd, robust SEs (the default),
  #   the first marker's label "... with the mean of the outcome, a share."
```

**The screenshot audit** (D5d; the method in Section 27). Every image of both documents, as rendered (each shot's crop with its markers, rasterized from the build's SVG), was checked against the owner's clean standard by a read-only agent, which opened each of the 110 images and proposed, for each artifact, a crop that removes it while keeping every marker at least 27 px inside, or a D6 retake. **13 shots are clean.** **26 are made clean by a tighter crop alone, and D5d changed their `crop:` lines** (only those lines of `shots.yaml`; each redrawn with `rm_shot()`, which stops on a marker outside its crop, and four looked at by eye). **71 still need the retake:** a crop fixes part of what 50 of them show, and none of what 21 show; D5d left those crops as they are, since a crop that fixes part of a shot can drop what its text discusses (a table's footnotes, for several results shots), and the clean retake replaces them. Across the 110: scroll bars in 94 shots, content cut off at an edge in 88, a row left selected in a list in 32, a focus outline in 6 (with a spell-check underline in the two name fields of Chapter 23's shots, counted as focus), and no tooltip, hover highlight, mouse pointer or personal detail. **The agent was unsure** of six: `first-library` (the highlighted row, selection or hover), `anatomy-panel` (the gold ring on the close button, focus or hover), `plots-resize` (the dashed outline, focus or hover, and perhaps meant, since the shot shows resizing), `formula-filter` (the filter's outline, perhaps jamovi's normal style), `ordreg-results` (footnotes perhaps below the horizontal scroll bar) and `save-columns` (its proposed crop drops a grid line); D6 settles them on the retaken images. **Marker clearance** (not an artifact of the standard, recorded for D6): in 39 crops a marker's center is less than 27 px from an edge, so its disc touches or is clipped by it, the closest `intreg-brackets-table` (17.6 px), `install-menu` (19.7 px) and `diagnostics-section` (19.9 px).

The shots with an artifact, every one the audit found:

| Shot | Artifacts found (D5d audit, the shot as rendered) | Status |
|---|---|---|
| `install-library` | scroll bar: vertical scroll bar at the right of the module list; cut off: third entry (jpower) cut off at the bottom of the list's scroll area; cut off: dimmed jamovi ribbon icons behind the dialog sliced at the top edge (crop margin outside the dialog) | partly by crop; D6 retake: list scroll bar: inside the dialog; jamovi shows it whenever the list overflows; jpower entry cut at the list's bottom: inherent to the scrolled list (retake only if a shorter list or a list scrolled to an entry boundary is wanted) |
| `install-sideload` | scroll bar: empty vertical scroll track with arrows at the right of the drop area; cut off: dimmed jamovi ribbon icons sliced at the top edge (crop margin outside the dialog) | partly by crop; D6 retake: empty scroll track inside the dialog's drop area |
| `install-menu` | selection highlight: cell cursor on row 1 of y (1.990) and the y column header highlighted; cut off: spreadsheet row 15 sliced at the bottom edge | D6 retake: row 15 sliced: marker 3 (y 445.7) needs the bottom at 473 or below, and row 15 starts at y 468; cell cursor / header highlight in the spreadsheet behind the menu; marker 1 clipped: its center is 19.7 px from the top edge; the tab bar above y 64 cannot be added cleanly |
| `install-installed` | scroll bar: vertical scroll bar with thumb at the right of the module list (marker 2 sits on it); cut off: dimmed jamovi ribbon icons sliced at the top edge (crop margin outside the dialog) | partly by crop; D6 retake: list scroll bar inside the dialog (the list is scrolled to raidermetrics) |
| `first-library` | focus outline: gold focus outline around the search box above the list; selection highlight: 'Simulated OLS data' row highlighted blue (marker 2 sits on it); selection or hover | D6 retake: search-box focus outline: inside the region (marker 2 needs top <= 89; the box is at y 62-82, and a top between would slice the blue jamovi header at the left); highlighted 'Simulated OLS data' row in the middle of the list (unsure: Unsure whether the blue row is a selection or a hover highlight.) |
| `first-spreadsheet` | scroll bar: data grid's vertical scroll bar at the right; scroll bar: data grid's horizontal scroll bar above the status bar; cut off: 'cluster_' column (header and cells) sliced at the right edge; cut off: row 28 partly hidden by the horizontal scroll bar; selection highlight: cell cursor on row 1 of y (1.990) and the y header highlighted | D6 retake: grid scroll bars: marker 3 (row count, y 758) sits by the horizontal bar; marker 2 needs the right edge >= 543 while the cluster_ column starts at 531; cluster_ column sliced; row 28 sliced; cell cursor / header highlight |
| `first-analysis` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Predictors and Model Terms boxes of the Model section cut at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar); selection highlight: cluster_id left highlighted (blue) in the variable list | partly by crop; D6 retake: options scroll bar in the middle; Probability Weights label clipped; cluster_id highlighted |
| `first-footnote-notice` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge | fixed by crop in D5d |
| `anatomy-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Predictors and Model Terms labels and boxes cut at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar); focus outline: gold ring around the close (arrow) button at the top right | partly by crop; D6 retake: Predictors/Model Terms cut: marker 5 (Model header, y 736) needs the bottom at 763 or below and the labels span y 760-772; Probability Weights label clipped; gold focus ring on the close button (unsure: Unsure whether the gold ring is keyboard focus or hover; the button is grey in every other panel shot.) |
| `anatomy-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge | partly by crop; D6 retake: vertical scroll bar: marker 1 (x 1242.4) needs the right edge at 1269 or beyond, and the bar starts at 1261 |
| `ols-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: variable list and Factors box sliced at the top under the panel's title bar ('f1' half visible); cut off: Covariate/Transformation table sliced at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar) | partly by crop; D6 retake: boxes sliced at the top: marker 1 needs top <= 326 and the sliced boxes reach y 425; Probability Weights label clipped (partly under marker 2) |
| `ols-panel-se` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: bottoms of the Predictors and Model Terms boxes sliced at the top, under the title bar | fixed by crop in D5d |
| `ols-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge | fixed by crop in D5d |
| `ols-diagnostics` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: 'Other variables' row sliced at the bottom edge; cut off: 1 px line of a hidden section header just under the panel's title bar (y 220) | partly by crop; D6 retake: 1 px sliver at y 220: marker 1 needs top <= 215 |
| `ols-diagnostics-results` | scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Normal Q-Q Plot cut at the bottom: the x-axis title 'Normal quantiles' sliced by the scroll bar | D6 retake: plot cut by the results pane's own viewport: scroll the results so the whole plot shows |
| `ols-clustered` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: bottoms of the Predictors and Model Terms boxes sliced at the top, under the title bar | fixed by crop in D5d |
| `ols-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: last row (f1: High income) and footnotes of the Coefficients table at the top of the results, its header cut off above; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from'); cut off: References list cut at the bottom by the scroll bar | D6 retake: options scroll bar in the middle; Coefficients table remnant at the top: marker 1 needs top <= 215 and the notes reach y 250; References cut at right and bottom: marker 5 needs the bottom at 734 or below |
| `ols-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Effect plot' checkbox row sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top (marker 2 needs top <= 154); x2 highlighted |
| `binreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Covariate/Transformation table sliced at the top (its header row hidden under the panel's title bar); cut off: next section header sliced at the bottom edge | fixed by crop in D5d |
| `binreg-results-or` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge | fixed by crop in D5d |
| `binreg-classification` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Logit radio button sliced at the top under the title bar (its 'Link' heading hidden) | fixed by crop in D5d |
| `binreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from') | D6 retake: options scroll bar in the middle; References cut at the right: marker 5 needs the bottom at 734 or below, where the References are |
| `binreg-roc` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: white list box sliced at the top of the options panel; cut off: References list cut at the bottom by the scroll bar | partly by crop; D6 retake: options scroll bar in the middle; horizontal scroll bar and References: marker 1 needs the bottom at 760 or below; box sliced at the top of the options (marker 2 needs top <= 154) |
| `ordreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: two boxes sliced at the top under the title bar; cut off: 'Plots' section header sliced at the bottom edge | fixed by crop in D5d |
| `ordreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge | fixed by crop in D5d (unsure: Unsure whether the Thresholds notes continue below the horizontal scroll bar; the last visible line looks complete. Top set to 154 (plain grey band and pane border in the raw) so that the top marker clears 27 px; the current crop leaves it 21.7 to 26.9 px from the top.) |
| `ordreg-vary` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: two boxes sliced at the top under the title bar; cut off: 'Terms in the model' and 'Vary across thresholds (terms)' boxes cut at the bottom edge; selection highlight: f1 left highlighted in 'Predictors in the model' | partly by crop; D6 retake: f1 highlighted in the middle of the image |
| `ordreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Average Marginal Effects table cut at the right edge (Upper column, '95% Confidence Interv'); cut off: footnotes sliced at the bottom edge | D6 retake: table wider than the results pane: retake with a wider results pane or a results-only shot |
| `ordreg-marginal-results` | scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: second footnote sliced at the bottom edge | partly by crop; D6 retake: the fix ends at the table's closing rule, so both footnotes are dropped; a retake is needed to show them whole |
| `ordreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Effect plot' checkbox row sliced at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `ordreg-brant` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: thin slices of two boxes at the top of the options panel; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from'); cut off: References list cut at the bottom | D6 retake: References: marker 1 needs the bottom at 655 or below; slices at the top: marker 2 needs top <= 155; marker 2 is 24.3 px from the right edge; the raw shows more References text to the right, so a wider crop is not clean |
| `mnreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Covariate/Transformation table sliced at the top (its header row hidden under the panel's title bar); cut off: next section header sliced at the bottom edge | fixed by crop in D5d |
| `mnreg-coefs` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: next table title 'Average Marginal Effects' sliced at the bottom edge | partly by crop; D6 retake: vertical scroll bar: marker 1 (x 1246.5) needs the right edge at 1274 or beyond |
| `mnreg-ame` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: next table title 'Tests of Each Predictor Across Outcomes' sliced at the bottom edge | fixed by crop in D5d |
| `mnreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: next table title sliced at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle |
| `mnreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Effect plot' checkbox row sliced at the bottom edge; cut off: 'References' heading sliced at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `fracreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Covariate/Transformation table header sliced at the top under the title bar | fixed by crop in D5d |
| `fracreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277) | fixed by crop in D5d |
| `fracreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Effect plot' checkbox row sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `fracreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from') | D6 retake: options scroll bar in the middle; References cut at the right: marker 5 needs the bottom at 734 or below |
| `poissonreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: cluster_id left highlighted (blue) in the variable list; cut off: 'Model' section header sliced at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar) | partly by crop; D6 retake: cluster_id highlighted; Probability Weights label clipped |
| `poissonreg-summary` | scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Coefficients table cut at the bottom: no closing rule and no footnotes | partly by crop; D6 retake: Coefficients table incomplete: marker 2 needs the table's title and header, and the rest is below the pane |
| `poissonreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: next table title 'Average Marginal Effects' sliced at the bottom edge | fixed by crop in D5d |
| `poissonreg-zi` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: cluster_id left highlighted (blue) in the variable list; cut off: 'Inflation predictors' and 'Inflation Model Terms' boxes cut at the bottom edge | partly by crop; D6 retake: cluster_id highlighted |
| `poissonreg-counts-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: white list box sliced at the top of the options panel; cut off: References list cut at the bottom (heading visible, list hidden) | partly by crop; D6 retake: options scroll bar in the middle; box sliced at the top (marker 2 needs top <= 154); References heading without its list: marker 1 needs the bottom at 760 or below |
| `poissonreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from') | D6 retake: options scroll bar in the middle; References cut at the right: marker 5 needs the bottom at 734 or below |
| `poissonreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Effect plot' checkbox row sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `nbreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: cluster_id left highlighted (blue) in the variable list; cut off: 'Model' section header sliced at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar) | partly by crop; D6 retake: cluster_id highlighted; Probability Weights label clipped |
| `nbreg-summary` | scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Coefficients row 'f1: High income' sliced at the bottom edge; no closing rule or footnotes | partly by crop; D6 retake: Coefficients table incomplete (the fix ends after 'f1: Middle income') |
| `nbreg-dispersion` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Incidence-Rate Ratios footnote sliced at the bottom edge | fixed by crop in D5d |
| `nbreg-zi` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: cluster_id left highlighted (blue) in the variable list; cut off: 'Inflation predictors' and 'Inflation Model Terms' boxes cut at the bottom edge | partly by crop; D6 retake: cluster_id highlighted |
| `nbreg-zi-results` | scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: last footnote ('Note. No p-value: ...') sliced at the bottom edge | partly by crop; D6 retake: the last footnote of the Zero Inflation table is dropped; a retake is needed to show it whole |
| `nbreg-ziscore` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Incidence-Rate Ratios table cut at the right edge ('95% Confider', no Upper column) and at the bottom | partly by crop; D6 retake: options scroll bar in the middle |
| `nbreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from') | D6 retake: options scroll bar in the middle; References cut at the right: marker 5 needs the bottom at 734 or below |
| `nbreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Effect plot' checkbox row sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `nbreg-counts-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: white list box sliced at the top of the options panel; cut off: References list cut at the bottom (heading visible, list hidden) | partly by crop; D6 retake: options scroll bar in the middle; box sliced at the top; References heading without its list: marker 1 needs the bottom at 760 or below |
| `tobitreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Covariate table sliced at the top (rows x1 and x2 without the header); cut off: 'Tests' section header sliced at the bottom edge | fixed by crop in D5d |
| `tobitreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Coefficients table cut at the bottom: last row at the edge, no closing rule or footnotes | partly by crop; D6 retake: Coefficients table incomplete: marker 2 needs its title (y 598) inside |
| `tobitreg-me-compare` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; cut off: 'Variables in the model', 'Focal variable' and 'Moderator' boxes cut at the bottom edge | D6 retake: no common blank line: a bottom above the boxes truncates the results' note; extending the bottom below the boxes (raw y 662) brings in the References heading and text |
| `tobitreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Elasticities list cut at the bottom edge (only 'Elasticity (ey/ex)' shown); cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from') | D6 retake: options scroll bar in the middle; Elasticities list cut; References cut at the right; marker 6 is 24 px from the bottom edge |
| `tobitreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Open plotted values as data' button sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `truncatedreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: Covariate table sliced at the top (rows x1 and x2 without the header); cut off: 'Tests' section header sliced at the bottom edge | fixed by crop in D5d |
| `truncatedreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Coefficients footnote sliced at the bottom edge | partly by crop; D6 retake: the fix ends at the Coefficients table's closing rule, dropping its footnotes |
| `truncatedreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from') | D6 retake: options scroll bar in the middle; References cut at the right: marker 6 needs the bottom at 779 or below |
| `truncatedreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Open plotted values as data' button sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `intreg-panel-bounds` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: cluster_id left highlighted (blue) in the variable list; cut off: variable list box cut at the bottom edge; cut off: Probability Weights box cut at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar) | partly by crop; D6 retake: variable list box runs off the bottom (any bottom slices it); Probability Weights label clipped; cluster_id highlighted |
| `intreg-panel-brackets` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: cluster_id left highlighted (blue) in the variable list; cut off: variable list box cut at the bottom edge; cut off: Probability Weights box cut at the bottom edge; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar) | partly by crop; D6 retake: variable list box runs off the bottom (any bottom slices it); Probability Weights label clipped; cluster_id highlighted |
| `intreg-brackets-table` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; cut off: Covariate table sliced at the top (row x2 only); cut off: 'Marginal Effects' section header sliced at the bottom edge | D6 retake: options scroll bar in the middle; table sliced at the top (marker 2 needs top <= 154); Marginal Effects header: no blank line common to both panes (a bottom at 662 drops the last line of the Bound Summary note); marker 2 is 17.6 px from the right edge and 26.2 px from the top (disc clipped) |
| `intreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge | fixed by crop in D5d |
| `intreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Variables in the model' box cut at the bottom edge; cut off: References text cut off at the right edge ('(Version 4.5', 'retrieved from'); cut off: References list cut at the bottom | D6 retake: options scroll bar in the middle; box and References at the bottom: marker 6 needs the bottom at 700 or below |
| `intreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: 'Open plotted values as data' button sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; x2 highlighted |
| `panelreg-panel` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: hh_weight left highlighted in the variable list; cut off: 'Model' section header sliced at the bottom edge; cut off: label 'Probability Weights (Pooled OLS, Fixed effects ...' clipped at the panel's right side | partly by crop; D6 retake: hh_weight highlighted; Probability Weights label clipped |
| `panelreg-estimator` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: a drop-down box sliced at the top under the title bar | fixed by crop in D5d |
| `panelreg-results` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: Coefficients footnotes: the second one sliced at the bottom edge | partly by crop; D6 retake: the fix ends at the Coefficients table's closing rule, dropping its footnotes |
| `panelreg-spec-tests` | scroll bar: options panel's scroll track and up arrow at the right edge; cut off: a drop-down box sliced at the top under the title bar | fixed by crop in D5d |
| `panelreg-marginal` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: References text cut at the right edge ('retrieved from CI') | D6 retake: options scroll bar in the middle; References cut at the right: marker 5 needs the bottom at 734 or below |
| `panelreg-margins-plot` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; scroll bar: results pane's horizontal scroll bar along the bottom edge; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: debt_ratio left highlighted in 'Variables in the model'; cut off: 'Effect plot' checkbox row sliced at the bottom edge; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top; debt_ratio highlighted |
| `terms-interaction` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: x1 and f1 highlighted in Predictors (with their degree spinners); cut off: top border of the next box sliced at the bottom edge | partly by crop; D6 retake: x1 and f1 highlighted (the selection is what the interaction button acts on) |
| `terms-square` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); selection highlight: x2 highlighted in Predictors (with its degree spinner); cut off: top border of the next box sliced at the bottom edge | partly by crop; D6 retake: x2 highlighted (the selection is what the square button acts on) |
| `terms-transformations` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: 'Predictors' and 'Model Terms' labels sliced at the top under the title bar | partly by crop; D6 retake: labels sliced at the top: marker 1 needs top <= 424, and the Predictors/Model Terms boxes run to y 427 |
| `terms-units-check` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; cut off: 'Cluster Variable' label, its box and the variable list sliced at the top under the title bar; cut off: label 'Probability Weights (Robust and Clustered SEs)' clipped at the panel's right side (jamovi clips it under the scroll bar); cut off: Predictors and Model Terms boxes cut at the bottom edge; cut off: a footnote of the previous table at the top of the results, cut at the right edge ('(Bellemare and', 'value at th') | D6 retake: no crop clears both panes: marker 2 (y 244) needs top <= 217 and the note runs to about y 195 while the options are sliced to y 255; at the bottom the results note lines and the Model header interleave |
| `margins-section` | scroll bar: options panel's scroll track and up arrow at the right edge; cut off: 'Variables in the model' box cut at the bottom edge | fixed by crop in D5d |
| `margins-conditional` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: 'Average marginal effects' checkbox sliced at the top under the title bar; selection highlight: f1 highlighted in 'Variables in the model'; cut off: 'Turning points' checkbox sliced at the bottom edge | partly by crop; D6 retake: f1 highlighted |
| `margins-elasticities` | scroll bar: options panel's scroll track and up arrow at the right edge; cut off: 'Variables in the model' box and the Moderator box sliced at the top under the title bar | fixed by crop in D5d |
| `se-choices` | scroll bar: options panel's scroll track and up arrow at the right edge; cut off: bottoms of the Predictors and Model Terms boxes sliced at the top under the title bar | fixed by crop in D5d |
| `diagnostics-section` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; cut off: References heading and its first line sliced at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle |
| `plots-margins` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; cut off: 'Tests' section header sliced at the top, under the panel's title bar; selection highlight: x2 left highlighted (blue) in the 'Variables in the model' list; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; Tests header sliced at the top (marker 2 needs top <= 154); x2 highlighted |
| `plots-effect` | scroll bar: options panel's vertical scroll bar (x 584-599), in the middle of the image; cut off: white list box sliced at the top of the options panel; cut off: References heading and its first line cut off at the bottom edge | partly by crop; D6 retake: options scroll bar in the middle; box sliced at the top (marker 2 needs top <= 154) |
| `plots-resize` | focus outline: dashed gold outline around the Margins Plot (jamovi's resize/selected state); scroll bar: results pane's vertical scroll bar at the right edge (marker 1 sits beside it) | D6 retake: dashed outline around the whole plot; scroll bar: marker 1 (x 1248.4) needs the right edge at 1275 or beyond (unsure: Unsure whether the dashed outline is focus or hover; it may be intended, since the shot shows resizing.) |
| `save-section` | scroll bar: options panel's scroll track at the right edge; cut off: 'Marginal Effects' section header sliced at the top edge (about 2 px) | fixed by crop in D5d |
| `save-columns` | cut off: f1 column sliced at the left edge ('e', 'ome'); cut off: ribbon cut at the top edge (only its group labels Clipboard, Edit, Variables show); scroll bar: data grid's vertical scroll bar at the right; cut off: row 17 sliced at the bottom edge; selection highlight: cell cursor on row 1 of Residuals (0.292) and the Residuals header highlighted | partly by crop; D6 retake: Residuals cell cursor and header highlight; the fix's right edge (562) avoids slicing the ribbon's Filters button but falls 3 px inside the Residuals column, so its right grid line is lost; markers 1 and 2 are 22.4 px from the current top edge; the fix moves the top up to 64 to include the whole ribbon (clean in the raw) (unsure: Proposed crop enlarges the top (raw shows the whole ribbon cleanly). Whether the lost right grid line is acceptable is for the owner.) |
| `plotted-values-button` | scroll bar: options panel's vertical scroll bar at the right edge (x 584-599); cut off: 'Uses the Focal variable and Moderator under Marginal Effects' sliced at the bottom edge | fixed by crop in D5d |
| `plotted-values-window` | scroll bar: data grid's vertical scroll bar; scroll bar: data grid's horizontal scroll bar; cut off: row 28 sliced by the horizontal scroll bar; selection highlight: cell cursor on row 1 of x1 (-3.428) and the x1 header highlighted; cut off: empty results pane cut at the right edge (the window's title-bar buttons are outside the crop) | D6 retake: grid scroll bars and sliced row: marker 2 (row count, y 758) needs the status bar; cell cursor; empty results pane cut at the right |
| `syntax-call` | scroll bar: results pane's vertical scroll bar at the right edge (x 1261-1277); cut off: Coefficients table cut at the bottom edge (title and CI header only) | fixed by crop in D5d |
| `formula-compute` | focus outline: gold focus outline around the name field 'ln_income'; selection highlight: the name 'ln_income' highlighted as selected text; focus outline: red spell-check underline under 'ln_income' (shown while the field has focus); cut off: round up-arrow button and the '>' chevron sliced at the right edge; cut off: 'Formula' list box cut at the bottom edge | partly by crop; D6 retake: focus outline, text selection and spell-check underline in the name field; Formula list box cut: marker 2 needs the bottom at 302 or below and the box runs past the crop |
| `formula-transform` | focus outline: gold focus outline around the name field 'income_k (2)'; selection highlight: the name 'income_k (2)' highlighted as selected text; focus outline: red spell-check underline under 'income_k (2)'; scroll bar: data grid's vertical scroll bar; cut off: spreadsheet rows cut at the bottom edge (row 4 sliced); cut off: 'debt_rat' column cut at the grid's right; selection highlight: cell cursor on row 1 of 'income_k (2)' and its header highlighted; cut off: results pane cut at the right and bottom edges | partly by crop; D6 retake: focus outline, text selection and spell-check underline in the name field |
| `formula-filter` | scroll bar: data grid's vertical scroll bar; scroll bar: data grid's horizontal scroll bar; cut off: row 13 sliced by the horizontal scroll bar; cut off: debt_ratio values cut at the grid's right; selection highlight: Filter 1 column header highlighted and the cell cursor on row 1; cut off: jamovi logo and 'version' text of the empty results pane cut at the right edge; focus outline: blue outline around the Filter 1 box (the filter being edited) | partly by crop; D6 retake: blue outline around the Filter 1 box (unsure: The fix drops the spreadsheet and results pane, which no marker points to. Unsure whether the Filter 1 box's blue outline is focus or jamovi's normal style for the active filter.) |
| `formula-functions` | scroll bar: scroll bars of the Functions and Variables lists in the drop-down; cut off: spreadsheet behind the drop-down sliced at the bottom edge (rows 1.560 / 3.844); cut off: a spreadsheet column sliced at the left edge ('n'); selection highlight: cell cursor in the spreadsheet behind the drop-down; cut off: 'Formula' list box cut by the drop-down and the bottom edge | D6 retake: the drop-down overlaps the spreadsheet down to y 495, so any bottom edge slices either the drop-down or the grid; list scroll bars inside the drop-down |

**Left to D6 by the owner** (2026-12-08, on D5d):
- **`shots.schema.json`:** widen the `chapter` pattern to `^(chapters|quick)/.+\.qmd$`, so that the seven `-panel-filled` entries above, whose chapter is the guide's page, validate.
- **`manual/messages/catalog.json`'s `source_files`:** the committed file says 67, and `generate_catalog.R` now reads 68 files of `R/` (excluding the generated `*.h.R`), the 68th being `R/00jmv.R`, which D5b added (`jmvtools::prepare()`, from `jamovi/00refs.yaml`). No code and no explanation differs: rerunning the generator changes that count alone, and D5d restored the committed file rather than commit the regenerated one. D6 reruns the generator and commits the file with the count it gives. *Note (D5f, 2026-12-08):* done in D5f's commit 1 (`29c01b7`), whose new code the generator had to add: the file says 68.

**For the 1.5.0 retake (D5f, 2026-12-08): the D5e audit's screenshot findings** (Section 29; the owner's decision 5 on D5e). Each is cured by the retake, with no separate console run; no PNG changed in D5f.

- **The weights label (W12) in three shots** (F-38): `first-analysis` and `anatomy-panel` show Linear Regression's old label "Probability Weights (Robust and Clustered SEs only)", as `ols-panel` does (D5a's list, above). The retake shows **Probability Weights (HC1 and Clustered SEs only)** in all three. Only `ols-panel`'s marker names the box by its label; the other two have no marker on it.

  *Note (D6b, 2026-12-10):* the label named here is D5a's. The label is now **Probability Weights (HC1 or CR1 only)** (W12), and the other ten analyses' weights boxes were relabeled too (W40, W41); the shots were retaken with them (Section 31).
- **`poissonreg-results`** (F-39) shows the old Goodness of Fit footnote (W6, on D5a's list), which teaches the reading the same page warns against. It is retaken and compared first.
- **Five widened results shots** (F-39, F-40, F-43; F-21, added on the owner's approval) for the guide's "In jamovi" pages whose table to read first is cut at the crop's edge, or prints at about 4 pt in the PDF beside the panel shot. Each is taken with the shot's own model, the options panel hidden and the results widened (`hide_panel`, `widen_results`), scrolled to the table, and cropped to the tables named, every footnote whole and nothing cut at an edge; its markers sit outside the tables (anchor `right` or `top-right` with a positive `dx`) and at least 27 px inside the crop. D6 then sets `quick/guide.yaml`'s `results` to the new id; the manual's chapters keep their own shots.

  | Shot | Model, as | Tables shown | Marked, as `read_first` names them |
  |---|---|---|---|
  | `tobitreg-results-wide` | `tobitreg-results` | Coefficients, with its footnotes | Coefficients |
  | `truncatedreg-results-wide` | `truncatedreg-results` | Coefficients, with its footnotes | Coefficients |
  | `ordreg-marginal-results-wide` | `ordreg-marginal-results` | Average Marginal Effects, with both footnotes | Average Marginal Effects |
  | `panelreg-results-wide` | `panelreg-results` (fixed effects, the defaults) | Coefficients and Specification Tests, with their footnotes | Coefficients (marker 1), Specification Tests (marker 2) |
  | `nbreg-results-wide` | `nbreg-dispersion` (with the exposure `months_observed`) | Incidence-Rate Ratios, Dispersion and Overdispersion Test, with their footnotes | Incidence-Rate Ratios (marker 1), Dispersion (marker 2), Overdispersion Test (marker 3) |

  *Note (the owner's approval of D5f, 2026-12-08):* `nbreg-results-wide` is the fifth, for F-21 (a): Negative Binomial Regression's table to read first became "Incidence-Rate Ratios, then Dispersion and Overdispersion Test" (`quickstart.yaml`), and `nbreg-dispersion`, which the guide's page uses until D6, marks only the last two. If the three tables do not fit one shot whole, D6 stops and asks the owner before splitting it.

  The other results shots of the guide's pages stay as they are (the owner's decision 5), at `rm_guide_pair_height` (2.7 in) beside the panel shot.
- **`ols-weights`, a new shot for task 16.4** (F-41): the task's figure, `ols-panel`, shows an empty weights box, a generic caption and a marker on the outcome transformation. D6 takes the shot below and switches `quick/16-tasks.qmd`'s 16.4 call from `ols-panel` to it:

  ```yaml
    - id: ols-weights
      chapter: quick/16-tasks.qmd
      data: sim_ols
      analysis: ols
      steps:
        - analysis: Linear Regression (Robust SE)
        - assign: {Dependent Variable: [y], Covariates: [x1, x2], Factors: [f1], "Probability Weights (HC1 and Clustered SEs only)": [w]}
      scroll:
        - {pane: options, to: "box:Probability Weights (HC1 and Clustered SEs only)", offset: 120}
      # crop: the options panel, from the Cluster Variable box down to the Standard Errors choices, nothing cut at an edge
      caption: "Probability weights in Linear Regression: w in the weights box, with Robust (HC1) standard errors, the default."
      alt: "The Linear Regression options panel scrolled to the Probability Weights (HC1 and Clustered SEs only) box, which holds w, with the Standard Errors choices below it and Robust (HC1) selected."
      markers:
        - {selector: "box:Probability Weights (HC1 and Clustered SEs only)", anchor: right, dx: -24, label: "The weight, w."}
        - {selector: "radio:Robust (HC1)", anchor: right, dx: 26, label: "Robust (HC1) standard errors, which weights need here, or Clustered (CR1)."}
  ```

  The second marker's selector is written as the driver's radio-button form; D6 uses whatever form the driver has for a radio button.
- **The guide's nine shots to come, made exact** (F-44): D5d's entries (above) give `ols-panel-filled`, `tobitreg-panel-filled` and `binreg-marginal-results` in full and the others by comment. These replace them where they differ, and `quick/guide.yaml`'s `pending` descriptions now say the same (D5f):
  - **`binreg-panel-filled`, `ordreg-panel-filled`, `mnreg-panel-filled`:** as `ols-panel-filled`, with Binary Regression (Logit/Probit) and `ybin_f` (`sim_binary`), Ordered Regression (Logit/Probit) and `y_ord_f` (`sim_ordinal`), Multinomial Regression (Logit/Probit) and `mode` (`sim_multinomial`), each with `x1` and `x2` in **Covariates** and `f1` in **Factors**; chapter `quick/06-binreg.qmd`, `quick/07-ordreg.qmd`, `quick/08-mnreg.qmd`; captions "<Analysis>'s options panel, with the worked example's variables in their boxes."; markers as `ols-panel-filled`'s.
  - **`fracreg-panel-filled`:** Fractional Regression (Logit/Probit), `sim_fractional`, chapter `quick/09-fracreg.qmd`, `assign: {"Dependent Variable (between 0 and 1)": [stock_share], Covariates: [x1, x2], Factors: [f1]}`; its first marker's selector `box:Dependent Variable (between 0 and 1)`, the label the panel shows.
  - **`tobitreg-panel-filled`:** after the assignment, the limits (`checkbox: {Upper limit: true}`, `text: {Upper value: 15}`; **Lower limit** is ticked at 0 by default), then the **Model** section closed (`collapse: Model`, a step D6 adds to the driver if it has none: one click on the section's title bar), so that the **Limits** sit just below the boxes. Crop: from the panel's title bar down to the **Upper value** row, nothing cut at an edge. Markers: the three of `ols-panel-filled`, and `{selector: "field:Upper value", anchor: right, dx: 26, label: "The limits, 0 and 15, the minimum step particular to Tobit Regression."}`. Alt: "The top of the Tobit Regression options panel with the Model section closed: contrib_pct in Dependent Variable, x1 and x2 in Covariates, f1 in Factors, and below them Limits, with Lower limit ticked at 0 and Upper limit ticked at 15."
  - **`truncatedreg-panel-filled`:** as Tobit's, with Truncated Regression, `sim_truncated`, chapter `quick/13-truncatedreg.qmd`, `assign: {Dependent Variable: [assets_k], Covariates: [x1, x2], Factors: [f1]}`, `text: {Lower value: 250}` (**Lower truncation limit** is ticked by default), the **Model** section closed so that **Truncation Limits** shows; the fourth marker on `field:Lower value`, "The truncation point, 250."
  - **`binreg-marginal-results` and `fracreg-marginal-results`:** as D5d's `binreg-marginal-results`, with the markers moved off the table: `{selector: "table:ame", anchor: top-right, dx: 26, dy: 14, ...}` and `{selector: "note:ame", anchor: right, dx: 26, ...}`, the crop widened on the right to hold them 27 px inside.
- **Alt texts** (F-53), which `shots.yaml` keeps until the retake: `plots-margins`, "… a rising curve that grows steeper from left to right, with a shaded confidence band, narrowest near the middle and widest at the right" (the band is narrowest near `x1` = 0); `intreg-results`, its Bound Summary table's first row, Exact value with 0 rows, named. D6 writes both into `shots.yaml` and checks them against the retaken images.
- **Every shot above** is opened and listed in D6's report, as the whole retake is.

**The clean mode of the screenshot driver** (specified in D5d, for D6 to build, test and use; not implemented here, since it needs jamovi to test). D6 adds it to `uitest/manual_shots.mjs`, tests it on a few shots, and then **retakes every shot of both documents in clean mode** with the 1.5.0 build.

- **What it is:** a mode of the driver (a flag, `--clean`, or a top-level `clean: true` in `shots.yaml`; D6 chooses), in which every shot is taken under the steps below, after the shot's own steps and scrolling and just before the screenshot. Without it the driver behaves as now, so the UI suite and the D2 and D3e runs stay reproducible.
- **1. Scroll bars hidden, the layout unchanged.** CSS injected into every frame of the window (the main page, the options panel's iframe and the results' iframe, with any frame created later included: a page or frame listener that injects again on navigation):
  `::-webkit-scrollbar { display: none; } * { scrollbar-width: none; }`.
  `display: none` on the scroll bar takes no width in Chromium's overlay-free layout, so a pane whose content had a scroll bar would gain its width and reflow. To keep the layout, D6 first measures each scrollable pane's `clientWidth` with the scroll bar, then sets on it `scrollbar-gutter: stable` together with the hidden scroll bar, or pads the pane by the scroll bar's width (`offsetWidth − clientWidth`), whichever leaves every marked element's box (`boundingBox()`) where it was. The test: on three shots (one panel, one results, one two-pane), the boxes of every marked element are equal, to the pixel, with and without the CSS.
- **2. Focus cleared.** `document.activeElement.blur()` in every frame, then a click on a neutral, non-interactive spot of the window (the results' background below the last table, or the ribbon's empty area) that changes no option and selects nothing; the driver checks that no option message was sent (the pacing log). A text box or editor that a shot needs open (Chapter 23's formula editors) is blurred without being closed, and its text selection removed (`getSelection().removeAllRanges()`); the spell-check underline goes with `spellcheck="false"` set on the field before the shot.
- **3. Selections cleared.** A variable left highlighted in a list (the variable list or a box: `cluster_id`, `hh_weight`, `f1`, `x2`, `debt_ratio` in the audit) is deselected: Ctrl+click on it, or the list's own clear, before the shot; the guard reads the boxes back, as now, so a deselection that moved a variable fails the shot.
- **4. The pointer off the window, and hover ended.** The mouse is moved outside the window's client area (as the driver now moves it to the corner, unless `keep_hover`), then the driver waits for hover effects to end: 300 ms and two animation frames, then a check that no element in any frame matches `:hover`. A shot with `keep_hover` (a menu that must stay open) keeps its pointer but still gets steps 1 to 3.
- **5. The crops.** After the retake, each shot's `crop` is checked against the clean standard: no table, row, label, box or control sliced by an edge, and every marker's center at least 27 px from every edge. The driver can help by writing, beside each shot's boxes, the boxes of the elements that touch the crop's edges, so a sliced element is found without opening every image; the report still opens and lists every image (CLAUDE.md, "Screenshots for a report").
- **6. Personal details.** The driver already empties jamovi's Recent list; it also confirms, from the page, that no text in the window holds the user's name, `C:\Users\`, the computer's name or an e-mail address, and fails the shot if one does.
- **7. The window's height** (the owner, D6, 2026-12-09). A named shot may use 1280 × 860 when its content cannot fit at 1280 × 800; the clean mode's checks and its layout proof still apply. In `shots.yaml` the shot carries `window_height: 860` (the schema allows 800, the default, or 860). The driver sets the window's content to 1280 × 860 at launch and again once the steps are done, since jamovi grows it by about 3 px during the steps, and fails the shot unless the page shows 1280 × 860 just before the screenshot; the PNG is 1600 × 1075. A taller window must not change any pane's width or any table's column layout: D6 compared every 860 take with its 800 take, element by element, and found none (Section 30).
- **The test on a few shots** (before the full retake): `poissonreg-panel` (a scroll bar and a selected variable), `first-footnote-notice` (scroll bars in a results pane), `formula-compute` (a focused field with selected text and a spell-check underline) and `plots-resize` (a shot whose outline may be meant): each retaken in clean mode and compared with its D3e image, box by box, and by eye.
- **What the retake covers:** every shot of `shots.yaml` (110 at D5d, plus the guide's nine), each image opened and listed in the report; the 13 shots the audit found clean are retaken too, since the 1.5.0 build retakes every shot (Section 8's note).

## 16. The chapter pattern

Settled in D3a (2026-12-06) and rewritten in the D3a revision for the owner's decisions on D3a (Section 10.4), MD-22 above all: **each analysis chapter is self-contained.** Chapters 4 and 5 are its first two instances, and D3b to D3d follow it as written here.

**The rule (MD-22).** A reader who opens only one analysis chapter can run the analysis, choose every option and read every table and plot, assuming only Part I (installing, opening data, running an analysis). The chapter says so in one line at its start, in italics after the opening paragraph: "*This chapter explains every option, table and plot of <analysis>, and assumes only Part I: installing the module, opening a data set and running an analysis.*"

**The quick start** (the owner, 2026-12-06, on the D3a revision). A Tip callout titled "Quick start", right after that line, of about 200 words, with seven parts in this order:

1. **Where:** the menu path, **Analyses** > **Econometrics** > the analysis's title;
2. **Minimum steps:** the boxes to fill before the tables appear;
3. **Defaults:** the defaults of the options the entry names, then one sentence on the sections that start closed and the checkboxes in them that start ticked (those that act only once another option is ticked named apart, with the option they wait for);
4. **Often changed:** the options users most often change, each with its place in the panel ("**Marginal Effects** > **Average marginal effects**") and a link to its section of the chapter;
5. **Read first:** the table to read first, linked to its subsection of The results;
6. **In R:** the call, with the analysis's defaults, on a bundled data set;
7. **A misreading to avoid:** one common misreading, in the writing standard's terms (Section 12): what the statistic shows, and what it does not.

- **One source:** `manual/quickstart.yaml` holds every analysis's quick start, and `rm_quickstart(<analysis>)` (`manual/R/quickstart.R`) inserts it in two places: at the top of the analysis's chapter (chunk `quickstart-<analysis>`) and in the Quick reference chapter (Section 4.4), with the same words.
- **Nothing the module's YAML holds is typed.** The helper reads the menu path from the `.a.yaml` (`menuGroup`, `menuSubgroup` when present, `menuTitle` or `title`); each option's label from the `.u.yaml` (the control's own label; for radio buttons, the Label that holds them; for a variable box, its box's label without a closing note in parentheses; otherwise the `.a.yaml` title) and the collapsible section it sits in; each default from the `.a.yaml` (a choice's title, ticked or unticked, a number with the `.u.yaml` suffix); and each table's title from the `.r.yaml`. The text names them as `{opt:<name>}`, `{label:<name>}` and `{table:<name>}`.
- **The render stops** on an option that the `.a.yaml` or `.u.yaml` lacks, a results item the `.r.yaml` lacks, an unknown placeholder, an `@sec-` link to a section that does not exist in the book, a chapter not in `_quarto.yml`'s list, a missing part, and an R call that fails on its bundled data set (each call is run at build time, so it cannot go stale).
- **The PDF:** the callout does not break across pages. In an analysis chapter it does not fit under the title and the opening paragraph, so it takes the chapter's second page whole. In the Quick reference chapter each quick start has a page of its own.
- **The status:** an analysis whose chapter is still a stub has `status: to come` and only its outcome and chapter, for the "Which analysis?" table; its quick start is written with its chapter.

**Headings.** An analysis chapter has six numbered sections, with these ids:

| Section | Heading | Id |
|---|---|---|
| 1 | The model | `sec-<analysis>-model` |
| 2 | Its assumptions | `sec-<analysis>-assumptions` |
| 3 | The options panel | `sec-<analysis>-panel` |
| 4 | The results | `sec-<analysis>-results` |
| 5 | A worked example | `sec-<analysis>-example` |
| 6 | Messages | `sec-<analysis>-messages` |

- **The model:** the equation (transpose notation, with alt text written in words), what the coefficients mean, how it is estimated, and a paragraph "When to use it" that names the analyses of the Econometrics menu for neighboring outcomes, by name (a chapter number is optional).
- **Its assumptions:** a list, each assumption with what it buys and what checks it (a diagnostic of the chapter, or none), ending with the reminder that no assumption of the model makes a coefficient causal.

**The options panel** has one level-3 subsection per part of the panel, in the panel's order: the variables, then what the analysis adds at the top of the panel (outcome transformation, event level and link, limits, unit and time), the Model section, the standard errors, the confidence interval, then each collapsible section (Marginal Effects, the analysis's own sections, Diagnostics, Tests, Plots, Save). Each subsection opens with the cover mark of its options (Section 17). **Every option is explained in full, the shared ones included:** what it does, its default and its range, what it changes in the results, on this analysis's scale (a probability, an expected count, a share, a latent index), and the message it can give.

- **Shared options** are rendered from the catalog `manual/options/shared.yaml` (below), one entry per option or group: `covariates`, `factors`, `cluster`, `weights`, `missing` (listwise deletion), `model-section`, `se-common` (the part of the standard errors every analysis shares), `ci`, `marginal-intro`, `ame`, `mem`, `pm`, `cme`, `turning`, `elasticities`, `tests`, `margins-plot`, `effect-plot` and `save-common`.
- **The analysis's own options** are hand-written: the Dependent Variable (what it may hold), each analysis's list of standard-error choices after `se-common`, its Save options after `save-common`, its diagnostics, and every option that only it has.
- **Where a shared option behaves differently** in the analysis, the chapter adds its own paragraph after the entry (a supplement), or writes its own paragraph instead of the entry (an override). Each phase's report lists both kinds.

**Shots,** each taken with the chapter's own worked-example model, so that the numbers on screen match the text, through `rm_shot()`, cropped at build time to the region the text discusses (Section 12.1). The shot comes after the text that introduces it, and before the text that reads it. Every analysis chapter shows:

1. the options panel, under the section's heading;
2. the results, under The results;
3. **the Marginal Effects section** open in the panel, with the Average Marginal Effects table in the results, markers on the section's title, the effect types, the conditional-effects boxes and the elasticities (id `<analysis>-marginal`), in the Marginal Effects subsection;
4. **the Plots section with the margins plot,** markers on the option and the plot, in the Plots subsection, with two or three sentences on what it shows, its numbers computed at build time;
5. the analysis's own shots (classification, ROC, diagnostics, and so on).

A shot that does not exist yet goes on the retake list (Section 15) with what it must show, and the chapter calls `rm_shot_pending(id, what)`, which prints a "Screenshot to come" Note and stops the render once the shot is in `shots.yaml`. A shot taken with another model (Chapter 16's `margins-section`, with an interaction, for example) does not stand in for a chapter's own.

**The results** have one level-3 subsection per group, each opening with its cover mark: the main tables; the analysis's own tables; marginal effects and elasticities; tests; diagnostics; plots and their values. **Every table and plot is read in full, the shared ones included:** its columns, in jamovi's order and words; its footnotes; what it shows and what it does not (a test that does not measure fit, a statistic that depends on a cutoff), in the words of the writing standard (Section 12). The shared tables come from the catalog: `tbl-ame-mem`, `tbl-pm`, `tbl-cme`, `tbl-turning`, `tbl-elasticities`, `tbl-tests` and `tbl-plots`.

**A worked example:** Section 4.2's models, each with its call as syntax mode writes it (`rm_example()`'s `source`), its tables (`rm_table()`, numbers formatted as jamovi's columns by `jmv_col()`), and a reading of the key numbers inline, hand-written in the chapter. It reads its own tables: it does not send the reader to another chapter for the reading. It ends with a check chunk that compares the module's numbers with the independent R implementation's committed reference (`rm_reference()`, `validation/reference/r_*.rds`), and that checks any claim the text makes about a shape or an order of the numbers, so that no number is typed, not even in a check.

**Messages:** every code the analysis can raise, **the shared features' codes included** (terms, margins, plots, elasticities, Save), read from its estimator's code path and the shared engines it calls (not from the catalog's `analyses` field, which is the file a code is raised in), in lists by topic through `rm_messages(keys, analysis)`: the rejections; the Notices and footnotes about the sample and the model; then those of the analysis's own features, of the marginal effects, tests and elasticities, of the diagnostics, and of the plots. Each entry:

- **leads with the message as the user sees it in jamovi,** in quotation marks: the catalog's wording, chosen in `explanations.yaml`'s `shown` field (the general one when a code has several, such as singular and plural, and per analysis when the analyses word it differently); each `{}` as a short description in italics, a description of a name (*the factor*, *the covariate's name*) or a symbol for a number or value (*n* rows, *k* coefficients, *G* clusters, *v*, *a* to *b*); a message of more than 40 words shortened to its first sentence and an ellipsis. Where the catalog lacks the wording, or the user sees a footnote of the layer's own, `shown` gives the layer's text and the file and line it comes from;
- then **(Stops the analysis.)** or **(Shown with the results.)**;
- then the explanation, written for every analysis that raises the code.

The internal code is not shown: it is the entry's hidden anchor, `#msg-<code>` on the web, `msg-<analysis>-<code>` in the PDF, where the whole book is one document and a label may occur only once. Notices without a code are named in a closing sentence. The render stops on a code without an explanation, a code with several wordings and no `shown` item for the analysis, a count of slot descriptions that differs from the message's `{}`, and a code listed twice in a chapter.

**The shared catalog,** `manual/options/shared.yaml`, holds one prose paragraph per shared option, group of options or table, written once for every analysis, with slots `{{name}}` for what varies by analysis (the slots are described in its `slots` list: the analysis's name, the outcome and the prediction, how to read an effect, the test statistic, how the interval is built, the defaults that differ, the labels that differ, and short analysis-specific sentences). Each chapter sets its slot values once, at the top (`sh <- rm_shared_for(list(...))`), and renders an entry with `sh("<id>")`. `rm_shared()` stops on an id that is not in the catalog, a slot left unfilled, a value for a slot the entry does not have, a slot not described, and any `{{` left over. An entry is written so that it reads as natural prose in every analysis: a slot may be an empty string where an analysis has nothing to add. A change to an entry changes every chapter, so it is checked against every analysis that uses it.

**Cross-references are optional** (MD-22). A reference to another chapter may point to more depth ("Chapter 17 compares the choices across the analyses"), but no sentence depends on it: a chapter never says "as in Linear Regression" or sends the reader elsewhere for a reading. References within the chapter (`@sec-<analysis>-...`) are free. References to Part I are allowed, and the text still reads completely without them. Each phase's report lists every reference from its chapters to another chapter, each with a note that the text reads without it.

**Callouts:** at most one or two per chapter, each on a choice that can mislead (Warning), a reading aid (Note) or a shortcut (Tip). The "Screenshot to come" Notes are not counted, nor is the quick start.

**Length** (set from Chapters 4 and 5 in the D3a revision): about **10,000 to 12,000 words** for an analysis chapter, counted in the rendered page's main text, tables, marker lists and the text of its equations included (Chapter 4: 11,827; Chapter 5: 10,995). About a third is the options panel and two fifths the Messages section. An analysis with fewer sections of its own can be shorter, and Chapters 9 and 10 (zero inflation, MD-13) longer.

**Rules added in D3b** (2026-12-06), where the pattern needed one:

- **Fragments of the shared catalog.** A passage that only some analyses use is written once under `fragments:` in `shared.yaml` and given as a slot's value `@name` (`R/shared.R`). The margins plot's **Lines by** (`@mp-lines-by`) and the one curve per category of Ordered and Multinomial Regression (`@mp-lines-categories`) are the first two. A fragment has no slots of its own.
- **Tables with label columns.** `rm_table(df, caption, left = n)` left-aligns the first `n` columns, as jamovi aligns its label columns (2 for an Outcome or Equation column before the Term, 3 for Factor, Level and Outcome), and a table repeats a group's label only on the group's first row, as jamovi does. On the web each table sits in a region that scrolls sideways when the table is wider than the text column, labeled with its caption and able to take the keyboard focus, so that a wide table never runs under the page's contents list.
- **A code that is both a rejection and a note** is listed once in a chapter, since a code is one anchor: the kind the analysis gives most often, with the other's behavior in its explanation (`dep_not_integer` in Chapter 9: the Notice, with the zero-inflated model's rejection explained there).
- **A shot to retake under a new specification** gets a new id when the old id is in `shots.yaml`, since `rm_shot_pending()` refuses an id that exists (`nbreg-ziscore` for `nbreg-score-test`).
- **A Level option in a quick start's defaults** reads "- None -, the analysis's default level" (`R/quickstart.R`), and the chapter says what that default is.
- **Overrides of the catalog** (written in the chapter in place of the entry): `turning` and `tbl-turning` in Ordered and Multinomial Regression, which give no turning points (a Notice instead), and `tests` and `tbl-tests` in Multinomial Regression, whose Tests section has its own three tests.
- **Length:** Chapters 6 to 10 run from about 11,500 to 17,000 words, the count chapters the longest (Section 19.2), with the options panel about a third and the Messages section about two fifths, as in Chapters 4 and 5.

**Rules added in D3c** (2026-12-06), where the pattern needed one:

- **The Tobit family's entries.** What Tobit, Truncated and Interval Regression share, whose wording does not fit the general entries (their marginal effects are one table per statistic, with **Evaluated** in place of the effect-type checkboxes, their elasticities one table per statistic, their plots a **Statistic** choice), is written once under the prefix `lim-` for options and `tbl-lim-` for tables, with slots for what differs (the limits, the statistics' labels and readings, the tests that check the model). The general entries they can use (`covariates`, `factors`, `cluster`, `weights`, `missing`, `model-section`, `se-common`, `ci`, `cme`, `turning`, `tests`, `margins-plot`, `effect-plot`, `link-test`, `save-common` and their tables) they use. No chapter of the three explains itself through another.
- **The tests' statistic has its own slot.** `tbl-tests` names the statistic of the Tests of Model Terms and Tests of Each Variable tables with the slot `test_stat` ($F$ or $\chi^2$), not with `stat`, the coefficient tables' $t$ or $z$. Chapters 4, 5, 6, 8, 9 and 10 had named it $t$ or $z$ (Section 20.4); each now sets `test_stat`. A call may still give any slot its own value, `sh("<id>", slot = "...")`, where one table differs from the chapter's slot.
- **A test whose reference covers a smaller model** than the chapter's worked example gets its own example call on the model the reference covers, and the text says why (Wooldridge's test in Chapter 14).
- **A variable computed in jamovi for an example** is computed in the examples file by a function its header names, and the chapter gives the jamovi formula (Chapter 13's bracket code `band`, the formula of D2's shots).
- **A p-value in running text** reads "p = .011" or "p < .001", through `peq()` (`R/format.R`).
- **A level-4 subsection** marks a labeled group of controls inside a panel section that the text links to (Chapter 13's **Limits for the other effects**).
- **Math for the PDF:** a transpose after a parenthesized group, `(x - y)^{\top}\beta`, is written for Typst as `)^topbeta`, which Typst refuses; the chapters name the group instead ($\tilde x_{it}$, $\Delta x_{it}$).
- **Overrides** (written in the chapter in place of the entry): `weights` and `missing` in Panel Regression, whose weights are constant within units and allowed with three estimators only, with no sum-of-weights footnote, and whose missing values include the unit and the time.
- **Length:** Chapters 11 to 14 run from about 13,200 to 16,500 words (Section 20.2), the options panel and the Messages section each about a third.

**Rules added in D3d** (2026-12-07), for Parts III and IV:

- **Part III chapters carry no cover marks.** They explain across analyses, and an item counts only in its own chapter (Section 17), so `coverage.csv` does not change.
- **A worked example without a committed reference on the bundled data** is checked at build against an independent computation in base R (a refit with `lm.fit()` or `glm()` and the statistic by its formula), and the chapter's comment says so. A main-effects example still checks against the committed references.
- **A reference to a chapter** is written `@sec-<id>`, which renders as "Chapter N" (or "Appendix A") in both formats (`rm-body.typ`'s show rule in the PDF), so a link adds no words. Open item 3 made the analysis chapters' references to Chapters 15 to 23 links in this way, and three explanations' references to Chapters 15 and 22.
- **Code shown and code run are one text** where an example is not an analysis call (Chapters 20 and 22): the code is a string in `examples/<chapter>.R`, printed with `rm_code()` and evaluated with `parse()`.
- **Shared text of two analyses that write it alike** (the outcome transformation of Linear and Panel Regression) is a catalog entry; an entry that holds a list is a literal block (`|-`), since a folded one joins its lines.
- **No number is typed in a check.** A check compares with a reference, a base-R computation or a value the chapter computes, never with a number read off a screenshot.

**Chunk labels** are unique across the book, since the PDF is one document (Section 13.3): each chapter's setup chunk is `setup-<chapter>`, and every other label starts with the analysis or chapter's short name (`ols-sh-…` for the chunks that render the shared text).

## 17. Coverage

The owner's addition of 2026-12-06 (D3a): **every option a user can see is explained in the manual,** and so is every table and plot.

- **The generator:** `manual/tools/options_map.R` reads every option of the eleven `.a.yaml` files (name, title), whether it has a control in jamovi's panel and its label and section there (`.u.yaml`), and every table and plot of the `.r.yaml` files (groups opened; an array's template once; Outputs counted as options; notes and Notices left to the messages catalog). It writes `manual/coverage.csv`: analysis, kind (option, table, plot), name, label, panel section, shown, excluded (the reason), chapter and section.
- **The chapter and section come from the text:** each section that explains an item carries a cover mark, an HTML comment `<!-- cover: <analysis>/<kind>/<name> ... -->`, which renders to nothing. The generator reads the marks of `index.qmd` and `chapters/*.qmd`, takes the chapter from the file and the section from the nearest heading above, and stops on a mark that names no item or an excluded one. The coverage file is generated; it is never edited by hand.
- **Excluded:** an option with no control in the panel is listed with its reason in the generator's `excluded_reasons`, and the generator stops on any such option without one. At D3a only `data` is excluded, in each of the eleven analyses (the data set itself, which jamovi passes to every analysis): every other option has a control.
- **The count at D3a:** 875 items, 11 excluded. Linear Regression: 55 of 55 options, 20 of 20 tables, 4 of 4 plots explained; Binary Regression: 57 of 57, 20 of 20, 3 of 3. The other nine analyses: none yet.
- **Each chapter phase reports its coverage the same way:** the generator's table for every analysis, and every uncovered item of the phase's analyses listed (`Rscript manual/tools/options_map.R <analysis> ...`).
- **D5's build fails on any user-visible option, table or plot that no chapter explains** (`options_map.R --check`, which stops when any shown item has no cover mark), as one of Section 5's build checks.
- **At D3b:** Ordered Regression 50 of 50 options, 18 of 18 tables and 2 of 2 plots in Chapter 6; Multinomial 48 of 48, 15 of 15 and 2 of 2 in Chapter 7; Fractional 50 of 50, 16 of 16 and 2 of 2 in Chapter 8; Poisson 59 of 59, 19 of 19 and 3 of 3 in Chapter 9; Negative Binomial 59 of 59, 21 of 21 and 3 of 3 in Chapter 10; Linear and Binary Regression as at the D3a revision. `--check` now checks the analyses named on the command line (all eleven when none is named), so that a phase can check its own chapters while later ones are stubs: it passes for the seven written analyses and stops for all eleven, on the 338 items of Chapters 11 to 14.
- **At D3c (all eleven complete):** Tobit Regression 61 of 61 options, 24 of 24 tables and 2 of 2 plots in Chapter 11; Truncated 56 of 56, 20 of 20 and 2 of 2 in Chapter 12; Interval 67 of 67, 25 of 25 and 2 of 2 in Chapter 13; Panel 56 of 56, 21 of 21 and 2 of 2 in Chapter 14; the seven analyses of Chapters 4 to 10 as at D3b. `options_map.R --check` passes for all eleven (exit status 0): 875 items, 11 excluded, 0 uncovered.
- **At D3d:** unchanged. Parts III and IV carry no cover marks, and Chapters 4 and 14 keep theirs where the shared outcome-transformation entries replaced their text; `options_map.R --check` exits 0 for all eleven, and `coverage.csv` is byte-identical to D3c's.
- **The per-chapter check** (the D3a revision, MD-22). Since each analysis chapter is self-contained, an analysis's item counts as covered only by a cover mark **in that analysis's own chapter** (`own_chapters` in the generator: `ols` in `chapters/04-ols.qmd`, `binreg` in `chapters/05-binreg.qmd`, and so on in menu order to `panelreg` in `chapters/14-panelreg.qmd`). A mark elsewhere, in Part III for example, is still read and listed in the chapter and section columns, but it does not count for the analysis. `coverage.csv` gains two columns, `own_chapter` and `in_own_chapter`; the printed table counts the items covered in the own chapter, and the list of what is not yet explained names any item marked only elsewhere. `--check` stops when any shown item has no mark in its analysis's own chapter. *At the D3a revision:* Linear Regression 55 of 55 options, 20 of 20 tables and 4 of 4 plots in Chapter 4; Binary Regression 57 of 57, 20 of 20 and 3 of 3 in Chapter 5; none uncovered.

## 18. D3a result (2026-12-06)

D3a ran from 4:20 PM to 4:56 PM on 2026-12-06, by the clock. It stopped before its commit (DECISION NEEDED in its report): it reached more than three choices that a careful reader could have made differently (standing rule 4; Section 18.6), and Section 12.1's presentation notes needed four files outside the prompt's list (Section 18.4).

### 18.1 Preflight

jamovi closed; the other Claude processes were the desktop app; `dev-1.5` and `origin/dev-1.5` at `7a1e485…`; the tree clean; `render.ps1` rendered the skeleton as D1 left it (29.2 s, veraPDF UA-1 PASSED).

### 18.2 The chapters

| Chapter | Sections | Words | Examples | Shots (crop) |
|---|---|---|---|---|
| Preface | About this edition (from `rm-edition`, the commit, jmvcore, `shots.yaml`'s versions, `0000.yaml`'s `minApp`); How to read this book (the parts, conventions, markers, callouts) | 774 | none | none |
| 1 Installing | Requirements; From the jamovi library (the placeholder kept, with an owner comment for R10); From a file (side-loading, one file per series, names from the edition); The Econometrics menu; Updating and removing; The R package (`remotes::install_github(...@release-<edition>)`) | 769 | none | `install-library`, `install-sideload`, `install-installed` (the dialog), `install-menu` (the ribbon and menu) |
| 2 A first analysis | Opening a bundled data set; Variables and their measure types; Running Linear Regression; Reading the results; Footnotes and Notices; Saving and reopening; Copying results | 1,575 | `examples/ols.R`, HC1 | `first-library` (the file menu), `first-spreadsheet` (the spreadsheet), `first-analysis` (below the ribbon), `first-footnote-notice` (the results) |
| 3 How every analysis works | The options panel; The variable boxes; The Model section; Standard errors; Probability weights; Missing values; Factors and their reference level; The results; Notices, footnotes and rejections; Results that are blanked instead of failing; Syntax mode | 1,957 | none | `anatomy-panel` (the panel), `anatomy-results` (the results) |
| 4 Linear Regression | the pattern's six sections | 5,910 | HC1, clustered, weighted | `ols-panel` (the panel), `ols-clustered`, `ols-diagnostics` (below the ribbon), `ols-results` (the results) |
| 5 Binary Regression | the pattern's six sections | 5,078 | logit (with odds ratios, classification, AUC), probit | `binreg-panel` (the panel), `binreg-classification`, `binreg-roc` (below the ribbon), `binreg-results-or` (the results) |

### 18.3 What else changed in `manual/`

- **`shots.yaml`:** a `crop` for each of the 18 shots, in the window's CSS pixels, with the key `"y"` quoted: R's YAML reader reads a bare `y` as TRUE (D2's finding), which first dropped every crop's `y`. The images are unchanged.
- **Helpers:** `R/format.R` gains `jmv_col()` and `jmv()` (a column formatted as jamovi's tables are: the decimals that give its smallest nonzero value three significant figures, checked against the D2 shots), `rm_coef_cells()` (a coefficient-style table's cells), and `pval()` leaves a missing value blank; `R/markers.R` stops on a crop without its four numbers or a marker outside the crop, and wraps each figure and its list in a `rm-shot` div; `R/messages.R` (new) gives `rm_messages()`; `R/examples.R` (new) gives `rm_example()`, `rm_code()`, `rm_reference()` and `rm_same()`; `R/setup.R` sources the two new files.
- **`examples/ols.R`** (new) and **`examples/binreg.R`** (rewritten): each example's options, written once.
- **`messages/explanations.yaml`:** 54 explanations, for the codes Chapters 4 and 5 list; the other 144 entries stay empty.
- **`tools/options_map.R`** and **`coverage.csv`** (Section 17).
- **Outside the prompt's list, for Section 12.1** (Section 18.4): `styles/rm-header.typ` (table headers in a box, which does not break), `styles/manual.scss` (`th { white-space: nowrap; }`), `styles/rm-body.typ` (figure captions left-aligned, as on the web), `filters/markers.lua` (the `rm-shot` div becomes a Typst block that does not break, so a shot and its list share a page).
- **Not done: the Part titles in the PDF** (D1's open item). `render.ps1` writes `_pdf.qmd` from `_quarto.yml`'s chapter lines and skips the `part:` lines, so `_quarto.yml` alone cannot add them; the fix is in `render.ps1`, outside D3a's list. For the owner (D3b or D5).

### 18.4 Where the outline, the prompt and the module disagreed

- **jamovi's numbers are not three decimals.** Section 3.3 says jamovi shows "3 decimals"; the D2 shots show each column with the decimals that give its smallest value three significant figures (SE 0.0527, t 18.16, F 73.4, log likelihood −1136). The tables follow the shots (`jmv_col()`).
- **The menu glyphs.** The text names jamovi's main menu and application menu in words, since Noto Sans has neither ☰ nor ⋮ and Typst refuses the PDF under UA-1 without them.
- **Section 12.1 needs files outside the list.** The prompt allows `manual/R/` helpers but not `styles/` or `filters/`, where the one-line headers, the same-page rule and the caption alignment live.
- **Panel Regression has no Cluster Variable box** and no sum-of-weights footnote; Chapter 3 says so.

### 18.5 The checks

- **Render:** web and PDF in 52.3 s; veraPDF UA-1 **PASSED**; 84 pages, tagged; SHA-256 `92FBF8C2…`.
- **External requests:** 0 from any of the six pages in headless Chrome from a local server; the one console 404 is the browser's `/favicon.ico`, as at D1.
- **Alt text:** 18 images in the six pages, 0 without alt text; every equation in the PDF has alt text (Typst refuses one without it under UA-1).
- **Links:** 0 broken internal links in the six pages.
- **The Stata word scan:** 0 hits in the six chapters' sources, their example files and the 54 explanations, and 0 in each page's main text. The rendered pages and the PDF name Stata only in the sidebar's and the contents' entry for Appendix C, "Correspondence with Stata"; D5's word scan must set the navigation aside.
- **Check chunks:** every worked example's numbers equal the committed references `r_ols_hc1`, `r_ols_cluster`, `r_ols_pw_hc1`, `r_binreg_logit_oim` and `r_binreg_probit_oim` within a relative 1e-6.

### 18.6 Choices a careful reader could have made differently

1. **The coverage column is generated from cover marks in the chapters,** not filled by hand in the coverage file: the text says what it explains, and the file follows. Chapter 3 carries no marks; each item is marked where its analysis chapter explains it.
2. **Every shared option is explained in each analysis chapter** (one sentence each, with a link to Part III) and counted as covered there, rather than left uncovered until Part III exists.
3. **The check chunks compare with the committed references of the independent R implementation** (`validation/reference/r_*.rds`, read only), rather than with values typed from the README or the tests; the book's build then reads `validation/`.
4. **The call shown is generated** from the options written once in `examples/<chapter>.R`, through the analysis's own `asSource()`, rather than written a second time as a string (as D1's sample did).
5. **A Messages section gives each code and its explanation,** not the message's wording, which Chapter 24 gives.
6. **Which codes a chapter lists:** read from the estimator's code path; the shared features' codes left to Part III except those of Linear Regression's outcome transformation; `bad_argument` listed, though only a call in R can raise it.
7. **Numbers in tables and text formatted as jamovi's columns** (`jmv_col()`), rather than with three decimals as Section 3.3 says (`num()`).
8. **Four retake additions for legibility** (Section 15), where the owner's rule covers only tables cut off by the window.
9. **The two menus named in words** rather than by their glyphs, in both formats.

*Note (2026-12-06):* the owner settled these on D3a (Section 10.4): 1, 3, 4, 7, 8 and 9 accepted; 2 superseded by MD-22; 5 redirected; 6 modified. The revision is Section 18.7.

### 18.7 The owner's decisions and the revision (2026-12-06)

The D3a revision ran from 5:40 PM to 6:18 PM on 2026-12-06, by the clock, on D3a's uncommitted work, and stopped before its commit for the owner's review. jamovi and Stata were not used.

**Preflight.** jamovi closed; one Claude Code session (the other Claude processes were the desktop app); `dev-1.5` and `origin/dev-1.5` at `7a1e485…`; `git status` showed exactly D3a's files (Sections 18.2 and 18.3); `render.ps1` rendered D3a's book in 51.7 s, veraPDF UA-1 PASSED.

**Decision 1, D3a's choices.**
- **Messages** (choice 5 redirected): `rm_messages(keys, analysis)` leads each entry with the message as jamovi shows it, in quotation marks, then (Stops the analysis.) or (Shown with the results.), then the explanation; the code is only the hidden anchor (`#msg-<code>` on the web, `msg-<analysis>-<code>` in the PDF). The wording comes from a new `shown` field in `explanations.yaml` (Section 16), set for the 77 codes the two chapters list; three codes whose catalog entry has no wording (`turning_point_outside`, `turning_point_units_blank`, `term_test_unavailable`) and `wald_rank`, which these two analyses show as a footnote of their own, take the layer's text with its file and line. `generate_catalog.R` keeps the field, since it keeps each entry whole.
- **Codes** (choice 6 modified): each chapter lists every code its analysis can raise, the shared features' included: Chapter 4 now 64 (43 at D3a), Chapter 5 56 (34). The 23 shared codes added got their explanations (77 explained in all, of 198). The Save options raise no code.
- **The four style files** are kept.

**Decision 2, the PDF.**
- **Numbers by chapter:** `rm-body.typ` numbers figures by chapter and each chapter's heading restarts the figure, table and equation counters; `rm-header.typ` defines the chapter's number (a letter in the appendices, which `render.ps1` marks) and the equation numbering. All 19 figures of the Preface and Chapters 1 to 5 now have the same numbers in both formats, Figure 1.1 to Figure 5.5. Tables and equations are unnumbered in both formats. A scratch document (outside the repository) confirmed the rules for figures across chapters and the appendices (1.1, 2.1, 2.2, A.1, with references from other chapters resolved to the figure's own chapter) and for numbered equations ((1.1), (A.1)). **Found:** a labeled equation cannot be numbered in the book as it stands, because `filters/math-alt.lua` wraps display math for its alt text before Quarto's cross-referencing sees the label; for D3d if a chapter needs a numbered equation.
- **The Part titles:** `render.ps1` writes each `part:` line of `_quarto.yml`, and "Appendices", as an unnumbered first-level heading on a page of its own (`rm-part()` in `rm-header.typ`), set larger than a chapter's title, as the web book's sidebar groups the chapters. They are in the PDF's contents too.
- **The Preface's two sections** are marked unnumbered: the PDF numbered them 0.1 and 0.2, the web not at all.

**Decision 3, MD-22.**
- **The catalog,** `manual/options/shared.yaml`, has 26 entries: 19 for options (`covariates`, `factors`, `missing`, `cluster`, `weights`, `model-section`, `se-common`, `ci`, `marginal-intro`, `ame`, `mem`, `pm`, `cme`, `turning`, `elasticities`, `tests`, `margins-plot`, `effect-plot`, `save-common`) and 7 for tables (`tbl-ame-mem`, `tbl-pm`, `tbl-cme`, `tbl-turning`, `tbl-elasticities`, `tbl-tests`, `tbl-plots`), with 19 slots. `R/shared.R` gives `rm_shared()` and `rm_shared_for()`.
- **Overrides:** none; every shared option and table of the two chapters is rendered from the catalog. **Supplements** (a paragraph after the entry, for behavior particular to the analysis): Chapter 4, the average and at-the-means effects equal to the coefficients in a model of main effects only; the elasticities under an outcome transformation and with predictions at or below 0; the margins plot as a straight line in a model of main effects only. Chapter 5, the effect on the probability varying from row to row; the elasticities being of the probability, not the odds; the reading of `plots-margins`. Hand-written by design: each analysis's dependent variable, standard-error choices, Save options, diagnostics and own options.
- **Chapters 4 and 5** follow the new pattern (Section 16): the opening line on Part I; every shared option and table in full, from the catalog; the worked examples and check chunks kept, with a reading of the HC1 model added to Chapter 4 in place of "Chapter 2 reads these two tables"; every message code in the new format. Chapter 5 uses `plots-margins` (cropped; its alt text passed in the chapter, Section 15) with three sentences whose numbers come from a third example, `margins` in `examples/binreg.R`, and a check chunk that tests the shape the text describes. `plots-effect` is not used: it was taken with an `x1 × x2` interaction that Chapter 5's model does not have.
- **Shots not yet taken:** `ols-marginal`, `binreg-marginal` and `ols-margins-plot` go on the retake list (Section 15), each with a "Screenshot to come" Note in its chapter.
- **Cross-references:** every reference from Chapters 4 and 5 to another chapter points to more depth, and the text reads completely without it. Chapter 4: Chapter 15 in the outcome transformation's Warning; Chapter 17 after the standard errors; Chapter 18 after the diagnostics; and, in the explanations it lists, Chapter 22 (`bad_argument`), Chapters 9 and 15 (`log_domain_outcome`), Chapter 15 (`ihs_outcome_poisson`) and Chapter 9 (`log_outcome_mean`). Chapter 5: Chapter 17, Chapter 18, and Chapter 22 in `bad_argument`'s explanation. No link to Part I remains, and no sentence says "as in Linear Regression".
- **Part III** is redefined (Sections 4.3 and 4.5), and the Preface's description of Parts I to III and Chapter 3's opening sentence say so.
- **Coverage** is counted per chapter (Section 17): 55 of 55 options, 20 of 20 tables and 4 of 4 plots of Linear Regression in Chapter 4; 57 of 57, 20 of 20 and 3 of 3 of Binary Regression in Chapter 5.
- **Length:** Chapter 4 11,827 words (5,910 at D3a), Chapter 5 10,995 (5,078), the options panel about a third and the Messages section two fifths of each; the target is now about 10,000 to 12,000 words (Section 16).

**A fact corrected.** Binary Regression's tests of model terms and of each variable are likelihood-ratio $\chi^2$ tests under model-based (OIM) standard errors and Wald $\chi^2$ tests under robust or clustered ones (`R/binreg_fit.R`, line 174; the footnote "Likelihood-ratio tests."), not Wald tests in every case, as D3a's Chapter 5 said.

**The checks.** The last render took 49.5 s, web and PDF; veraPDF UA-1 PASSED; 110 pages, tagged. The six pages made 0 requests to another host (the one console 404 is the browser's `/favicon.ico`), have 19 images, 0 without alt text, and 0 broken internal links. The Stata word scan of the chapters, examples, explanations, the shared catalog and the helpers found 0 hits. `shots.yaml` changed only in crops (19 crop lines: D3a's 18 and `plots-margins`).

## 19. D3b result (2026-12-06)

D3b ran from 8:18 PM to 9:29 PM on 2026-12-06, by the clock, and stopped before its commit for the owner's review. jamovi and Stata were not used.

### 19.1 Preflight

jamovi closed; one Claude Code session (the other Claude processes were the desktop app); `dev-1.5` and `origin/dev-1.5` at `8aafcc7…`; the tree clean; `render.ps1` rendered D3a's book in 61.7 s, veraPDF UA-1 PASSED.

### 19.2 The chapters

| Chapter | Words | Worked examples, and the references their check chunks use | Shots (crop) | To come |
|---|---|---|---|---|
| 6 Ordered Regression | 14,214 | ordered logit with odds ratios, predictive margins and the Brant test (`r_ordreg_ord_po_logit_oim`); ordered probit (`r_ordreg_ord_po_probit_oim`); the margins plot of `x1`, its shape checked | `ordreg-panel` (panel), `ordreg-vary` (below the ribbon), `ordreg-brant` (panel and table), `ordreg-results` (results) | `ordreg-marginal`, `ordreg-margins-plot` |
| 7 Multinomial Regression | 12,427 | multinomial logit, base Car, with relative risk ratios, predictive margins, the tests across outcomes and the tests for combining outcomes (`r_mnreg_logit_oim_b1`, its likelihood-ratio tests); the margins plot of `x1` | `mnreg-panel` (panel), `mnreg-coefs`, `mnreg-ame` (results) | `mnreg-marginal`, `mnreg-margins-plot` |
| 8 Fractional Regression | 11,519 | fractional logit, robust SEs, with odds ratios and predictive margins (`r_fracreg_logit_robust`; the outcome summary against the data); fractional probit (`r_fracreg_probit_robust`); the margins plot of `x1` | `fracreg-panel` (panel), `fracreg-margins-plot` (panel and plot; its alt text passed in the chapter), `fracreg-results` (results) | `fracreg-marginal` |
| 9 Poisson Regression | 15,132 | Poisson with exposure, robust SEs, goodness of fit and the frequency table (`r_countreg_poisson_robust`, its frequency predictions included); zero-inflated Poisson of `late_payments_zi` on `x2` and `f1` (`r_zi_zip_robust`); the margins plot of `x1` | `poissonreg-panel` (panel), `poissonreg-zi` (below the ribbon), `poissonreg-counts-plot` (panel and plot), `poissonreg-results` (results) | `poissonreg-marginal`, `poissonreg-margins-plot` |
| 10 Negative Binomial Regression | 17,038 | negative binomial with exposure, model-based SEs, with the score test on `x1`, `x2`, `w`, `f1` (`r_countreg_nb2_oim`; `r_zi_score`, case `lp`); the same score test for `late_payments_zi` (`r_zi_score`, case `readme`); zero-inflated negative binomial on `x2` and `f1` (`r_zi_zinb_oim`); the margins plot of `x1` | `nbreg-panel` (panel), `nbreg-dispersion` (results) | `nbreg-zi`, `nbreg-ziscore`, `nbreg-marginal`, `nbreg-margins-plot`, `nbreg-counts-plot` |

Words are counted as in Section 18.7 (Chapter 4 now 11,851, Chapter 5 11,191, by the same count). Chapter 25 holds seven quick starts and lists the four to come.

### 19.3 What else changed in `manual/`

- **`options/shared.yaml`:** 19 new entries, 11 new slots and two fragments (45 entries, 28 slots). New: `ep-categories`, `link-test`, `save-probs`, `tbl-outcome-rows` and `tbl-link-test` (the categories of the outcome and the link test, shared by Ordered, Multinomial, Fractional and the count models); `count-dep`, `exposure`, `irr`, `count-summary`, `counts-plot`, `tbl-irr`, `tbl-count-summary`, `tbl-freq` and `plot-counts` (the counts); `zi-section`, `zi-options`, `zi-effects`, `tbl-zi-coefs` and `tbl-zi` (zero inflation, MD-13 as amended). Changed: `margins-plot`, whose Lines by and band default became the slots `mp_lines` and `mp_band`, so that Chapters 4 and 5 gain two slot values each and render the same text.
- **Supplements** (a paragraph after an entry): the outcome's categories in Ordered and Multinomial Regression (effects by category, the elasticities of a category's probability); the slope of a nonlinear mean (Fractional, Poisson, Negative Binomial); ey/dx in the count models; the Brant, varying-coefficient and dispersion paragraphs, which are each analysis's own. **Overrides:** `turning` and `tbl-turning` (Chapters 6 and 7), `tests` and `tbl-tests` (Chapter 7).
- **Helpers:** `R/shared.R`, fragments; `R/quickstart.R`, a Level option's default; `R/format.R`, `rm_table(left = )` and the web table region; `styles/manual.scss`, the region's style; `tools/options_map.R`, `--check` scoped to the analyses named.
- **`messages/explanations.yaml`:** 61 new explanations (138 of 198 codes explained), six rewritten so that they hold for every analysis that raises them (`separation_complete`, `separation_quasi`, `separation_combination`, `level_predicts_perfectly`, `ratio_product`, `dep_not_numeric`), and `shown` items added for the new analyses. Applied through a patch tool that writes with the generator's own writer, checked byte-identical on a round trip first.
- **`quickstart.yaml`:** five quick starts. **`examples/`:** five files. **`shots.yaml`:** 17 crop lines, nothing else.
- **Chapters 4 and 5:** two slot values each; their rendered text differs from D3a's only in the six rewritten explanations (Chapter 4: `dep_not_numeric`; Chapter 5: the other five), checked by a text diff of the pages.

### 19.4 Where the outline, the prompt and the module disagreed

- **Ordered Regression's second model** (Section 4.2: `x2` varying across thresholds) has no committed reference on the bundled data: the references of the generalized model use `sim_ordinal_npo.dta`, which is not bundled. The chapter explains it with its shot and its tables, and its worked example uses the proportional odds model, logit and probit, which `r_ordreg_ord_po_*` cover.
- **The score test's shot** (`nbreg-score-test`) was taken with no inflation predictors, a specification no reference covers; the example uses the references' `x1`, `x2`, `w` and `f1`, and the shot goes on the retake list as `nbreg-ziscore`.
- **Turning points** do not exist in Ordered and Multinomial Regression (a Notice instead), and **Multinomial Regression has no Tests of each term**: the catalog's entries could not describe either, so the chapters override them.
- **The margins plot's Confidence band** starts unticked in Ordered and Multinomial Regression, ticked elsewhere; those two have **One panel per category** in place of **Lines by**.
- **`base_level_not_found`** never reaches the user: the layer falls back to the default base outcome with a Notice. It is not listed.
- **Wide tables** (an Outcome or Equation column, or the Poisson Outcome Summary) ran under the web page's contents list; they now scroll inside the text column.

### 19.5 The checks

- **Render:** the last render took about 2 minutes, web and PDF; veraPDF UA-1 **PASSED**; 286 pages, tagged; SHA-256 `6f06b884…`.
- **Web:** the Preface, Chapters 1 to 10 and Chapter 25 make 0 requests to another host (the console 404 on two pages is the browser's `/favicon.ico`), and have 35 images, 0 without alt text, and 0 broken internal links; every page is 1,280 px wide at a 1,280 px window. Figure numbers are equal in both formats, 1.1 to 10.2 (35 figures).
- **Coverage:** 0 uncovered in each of the seven written analyses' own chapters; `--check` passes for them.
- **Check chunks:** every worked example's numbers equal the committed references within a relative 1e-6, and every claim of a reading about a shape or an order is checked.
- **The Stata word scan:** 0 hits in the five chapters, Chapter 25, the examples, the explanations, the shared catalog, the quick starts and the changed helpers.
- **The files:** `git diff --name-only 8aafcc7` and the new files are all on the prompt's list; no `temp/`.

### 19.6 Choices a careful reader could have made differently

*Note (2026-12-06):* the owner accepted all sixteen (Section 10.6).


1. **Ordered Regression's worked example** keeps the proportional odds model, logit and probit, and explains the model with `x2` varying through its shot and tables only, since no committed reference covers that model on the bundled data.
2. **Fragments** (`@name`) were added to `rm_shared()` so that the margins plot's two kinds of curves are each written once, rather than splitting the entry in three or overriding it in two chapters.
3. **Overrides**, not new entries, for turning points in Chapters 6 and 7 and for the Tests section in Chapter 7, since each is particular to one or two analyses.
4. **Six shared explanations were rewritten** to hold for every analysis that raises the code, which changes their text in Chapters 4 and 5, rather than kept as they were with a second wording for the new analyses (the format has one explanation per code).
5. **`dep_not_integer` is listed once in Chapter 9,** as its Notice, with the zero-inflated model's rejection explained there; Chapter 10 lists the rejection.
6. **`base_level_not_found` is not listed,** since the layer turns it into a Notice and the default base outcome.
7. **The score test's example uses the references' specification,** `x1`, `x2`, `w` and `f1` as candidates, with `w` described as playing no part in how the counts were simulated; the shot goes on the retake list under a new id.
8. **Chapter 10 adds two shots beyond the outline,** its Zero Inflation section (`nbreg-zi`) and its counts plot, since it explains both in full.
9. **Two retakes for legibility,** `fracreg-results` (its Coefficients table below the view) and `poissonreg-zi` (window-wide), under D3a's choice 8.
10. **Wide tables scroll in a labeled, focusable region on the web,** their label columns left-aligned and a group's label shown once, as jamovi does; this changes the HTML of Chapters 4 and 5, not their text.
11. **`--check` checks the analyses named** on the command line, so that it passes for a phase's own chapters while later ones are stubs.
12. **A Level option's default** reads "- None -, the analysis's default level" in a quick start.
13. **The quick starts' choices:** read first, the Average Marginal Effects in Chapters 6 to 8, the Incidence-Rate Ratios in Chapter 9, and the Dispersion and Overdispersion Test in Chapter 10; the options often changed as each lists.
14. **The wordings shown** for codes with several (Chapter 6: `dep_categories_after_levels` 1, `empty_category` 4, `negative_probabilities` 4, `separation_vary` 3; Chapter 7: `level_outcome_empty` 1, `separation_split` 18; Chapter 9: `inflation_not_identified` 3, `inflate_separation_split` 3, the inflation covariates' form; Chapter 10: `ziscore_guard` 3, `ziscore_baseline` 2).
15. **The lengths,** about 14,200, 15,100 and 17,000 words for Chapters 6, 9 and 10, above the 10,000 to 12,000 target, from their own sections and, in 9 and 10, zero inflation in full.
16. **A third example call per chapter** for the margins plot's reading, as Chapter 5 has, so that its numbers come from the module and its shape is checked.

## 20. D3c result (2026-12-06)

D3c ran from 9:52 PM to 11:02 PM on 2026-12-06, by the clock, and stopped before its commit for the owner's review. jamovi and Stata were not used.

### 20.1 Preflight

jamovi closed; one Claude Code session (the other Claude processes were the desktop app); `dev-1.5` and `origin/dev-1.5` at `d64abda…`; the tree clean; `render.ps1` rendered D3b's book in about 2 minutes, veraPDF UA-1 PASSED, stderr empty.

### 20.2 The chapters

| Chapter | Words | Worked examples, and the references their check chunks use | Shots (crop) | To come |
|---|---|---|---|---|
| 11 Tobit Regression | 14,804 | `contrib_pct` censored at 0 and 15, model-based SEs, the four marginal effects averaged over the rows, the heteroskedasticity, normality and link tests (`r_limreg_tobit_two_oim`; `r_diag_limreg`, spec `tobit`; `r_diag_linktest`, tobit OIM); the margins plot of `x1` on the observed mean, its shape checked | `tobitreg-panel` (panel), `tobitreg-me-compare` (panel and table), `tobitreg-results` (results) | `tobitreg-marginal`, `tobitreg-margins-plot` |
| 12 Truncated Regression | 13,245 | `assets_k` truncated below at 250, model-based SEs, the three marginal effects, the predictive margins and the link test (`r_limreg_truncated_lower_oim`; `r_diag_linktest`, truncated OIM); the margins plot of `x1` on the mean in the truncated population | `truncatedreg-panel` (panel), `truncatedreg-results` (results) | `truncatedreg-marginal`, `truncatedreg-margins-plot` |
| 13 Interval Regression | 16,456 | `contrib_lo` and `contrib_hi`, model-based SEs, the four marginal effects at the limits 0 and 15, the three diagnostics (`r_limreg_interval_band_oim`, its `two_` margins; `r_diag_limreg`, spec `band`; `r_diag_linktest`, interval OIM); the same bands as bracket codes through a computed `band`, whose bounds equal the two variables' row for row and whose estimates are identical; the margins plot of `x1` on the observed mean | `intreg-panel-bounds`, `intreg-panel-brackets` (panel), `intreg-results` (results), `intreg-brackets-table` (panel and table) | `intreg-marginal`, `intreg-margins-plot` |
| 14 Panel Regression | 15,524 | fixed effects with cluster-robust SEs and the Hausman test, its robust form (`r_panel_b_fe_cluster`; the statistic from `r_panel_b_re_cluster`); random effects with the Hausman test (`r_panel_b_re_cluster`; the LM statistic from `r_panel_b_re_model`, since it uses the pooled residuals); fixed effects on the unbalanced panel (`r_panel_u_fe_cluster`); Wooldridge's test on `income_k` and `debt_ratio` (`r_diag_panel`, spec `balanced`); the margins plot of `income_k`, its slope checked | `panelreg-panel`, `panelreg-estimator` (panel), `panelreg-results` (results), `panelreg-spec-tests` (panel and table) | `panelreg-marginal`, `panelreg-margins-plot`; `panelreg-spec-tests` to retake |

Words are counted in the rendered page's main column, as at D3b. Shown without a reference check: the normality test's bootstrap p-values (499 replicates, the default; the references' p-values use 9,999, and the CM statistics are checked), Chapter 12's predictive margins by level (checked by the identity that their differences are the levels' marginal effects, which are referenced), and the plotted values beyond the checks of their shape. Chapter 25 holds all eleven quick starts and no list of quick starts to come.

### 20.3 What else changed in `manual/`

- **`options/shared.yaml`:** 22 new entries and 17 new slots (67 entries, 45 slots). For the Tobit family: `lim-se`, `lim-scale`, `lim-me-section`, `lim-me-xb`, `lim-me-ystar`, `lim-me-e`, `lim-me-pr`, `lim-pm`, `lim-cme-scale`, `lim-elasticities`, `lim-plot-stat`, `lim-het`, `lim-cm`, and the tables `tbl-lim-fit`, `tbl-lim-coefs`, `tbl-lim-scale`, `tbl-lim-me`, `tbl-lim-compare`, `tbl-lim-pm`, `tbl-lim-elasticities`, `tbl-lim-het`, `tbl-lim-cm`; slots `lim_ab` to `cm_draws`. **Changed:** `tbl-tests`, whose statistic is now the slot `test_stat` (Section 16).
- **Supplements:** a level at a limit (Tobit) or open on one side (Interval); the four statistics' link (Tobit); one missing bound as an open side (Interval); the Interval tables' limits footnote; Panel's predictive margins and elasticities under fixed effects and first differences, and its margins plot under first differences. **Overrides:** Panel's `weights` and `missing`. **Written in the chapter:** Panel's outcome transformation and its three tables, as Chapter 4 writes Linear Regression's (Section 20.6, choice 2).
- **`messages/explanations.yaml`:** 60 new explanations (196 of 198 codes explained; Section 20.4 names the two left), `shown` items for the new analyses, and five shared explanations extended, through D3b's patch tool after a byte-identical round trip: `separation_split`, `separation_combination` and `not_converged` gained a sentence on Tobit and Interval Regression; `weights_se_not_allowed` one on Panel Regression; `dep_constant`'s closing parenthesis, which said that Panel Regression shows a constant outcome as a note, now names Linear Regression only.
- **`quickstart.yaml`:** four quick starts. **`examples/`:** four files. **`R/format.R`:** `peq()`. **`shots.yaml`:** 13 crop lines, nothing else. **`coverage.csv`:** regenerated.
- **Chapters 4, 5, 6, 8, 9 and 10:** one slot value each, `test_stat`. Their rendered text differs from D3b's in the tests' statistic (Chapter 4 now $F$, the others $\chi^2$) and in the five explanations they list, and nowhere else, by a text diff of the pages against D3b's commit rendered outside the repository. Chapters 1 to 3 are unchanged.

### 20.4 Where the outline, the prompt and the module disagreed

- **No bracket code in the bundled data.** Section 4.2's "the same data as bracket codes" needs a code `sim_tobit` does not hold. Chapter 13 computes `band` with the formula of D2's shots, as a reader would in jamovi; its bounds equal `contrib_lo` and `contrib_hi` row for row, so the band reference covers it.
- **Wooldridge's test** has a committed reference only for `savings_pct` on `income_k` and `debt_ratio`, not for the chapter's model with `employment`, so the example runs it on that model (F = 36.811, equal to the reference).
- **The tests' statistic in Chapters 4 to 10.** The shared `tbl-tests` used the coefficient tables' slot `stat`, so Chapters 5, 6, 8, 9 and 10 called the tests' statistic $z$ and Chapter 4 $t$, where jamovi shows $\chi^2$ and $F$. Fixed through the new slot `test_stat`.
- **`dep_constant`'s explanation** said that Panel Regression shows a constant outcome as a note; Panel Regression rejects it (`R/panelreg_fit.R`). Fixed.
- **Panel Regression has no Diagnostics section** (Wooldridge's test is among the Model options), **no Cluster Variable box** and no link test; **Truncated Regression has no heteroskedasticity or normality test.** Each chapter says so.
- **Interval Regression's** observed mean, mean between the limits and probability, and their plots, need a limit set under Marginal Effects, which the outline does not name; Chapter 13 explains them with **Limits for the other effects**.
- **A possible module defect, for the owner (standing rule 7):** under fixed effects with predictive margins ticked, a factor omitted as time-invariant (`region`) shows its reference level's margin with an SE of about $10^{-8}$ and a $z$ of about $10^9$, beside its other levels' "omitted". The FE intercept makes the average prediction equal the outcome's mean, so the SE is zero in exact arithmetic, but the test against zero is printed. No chapter shows that table under fixed effects.
- **Two explanations remain empty from earlier chapters:** `base_level_not_found` (not listed, D3b's choice 6) and `constraint_test_wald_weights`. D5's build check fails on an empty explanation.

### 20.5 The checks

- **Render:** the last render took 3 min 13 s, web and PDF; veraPDF UA-1 **PASSED**; 426 pages, tagged; SHA-256 `5a5622d8…`.
- **Web:** the Preface, Chapters 1 to 14 and Chapter 25 make 0 requests to another host (the console 404 on the Preface is the browser's `/favicon.ico`), and have 48 images, 0 without alt text, and 0 broken internal links; every page is 1,280 px wide.
- **Figure numbers:** equal in both formats, 1.1 to 14.4 (48 figures).
- **Coverage:** 0 uncovered in each of the eleven analyses' own chapters; `options_map.R --check` exits 0 for all eleven.
- **Check chunks:** every one passes, against the references within a relative $10^{-6}$, and every claim of a reading about a shape, an order or a size is checked.
- **The Stata word scan:** 0 hits in the four chapters, Chapter 25, the examples, the explanations, the shared catalog, the quick starts and `R/format.R`, and 0 in the main text of Chapters 4 to 14 and 25.
- **The writing standard:** no "significant" as a verdict and no causal verb in the new text; 23 mid-sentence semicolons became sentence breaks or "and" clauses (15 in the chapters, 3 in the catalog, 5 in the explanations), list separators kept; each test's reading says what a rejection shows and what it does not.
- **The files:** `git diff --name-only d64abda` and the new files are all on the prompt's list; no `temp/`.

### 20.6 Choices a careful reader could have made differently

1. **New `lim-` entries** for the Tobit family's marginal effects, elasticities, scale, diagnostics and tables, rather than more slots in the general `ame`, `mem`, `elasticities` and `tbl-ame-mem`, whose wording describes checkboxes these analyses do not have.
2. **Panel's outcome transformation and its three tables** are written in Chapter 14, close to Chapter 4's wording, rather than moved to the catalog, since Chapter 4 writes them by hand and may change only where a shared entry it uses must change. One entry for both could follow in D3d.
3. **Panel's `weights` and `missing` are overrides,** since the catalog's text names a cluster variable and a sum-of-weights footnote that Panel Regression does not have.
4. **Wooldridge's test on a smaller model,** the one its reference covers, as a fourth example call, rather than on the chapter's model without a reference check.
5. **The bracket codes through a computed variable,** mirroring D2's shots, rather than leaving bracket mode without a worked example.
6. **The `test_stat` slot,** which changes one phrase of Chapters 4, 5, 6, 8, 9 and 10, rather than per-call values in D3c's chapters only.
7. **The margins plots of the Tobit family on a statistic other than the default** (the observed mean, or the mean in the truncated population), since the default latent mean is a straight line; the shots to come name the statistic.
8. **The heteroskedasticity test's reading** in Chapters 11 and 13 names the simulation's design (a constant $\sigma$, rows correlated within 40 clusters) beside the p-value of about .01.
9. **`tobitreg-marginal` is on the retake list** although `tobitreg-me-compare` shows the Marginal Effects section, since its markers are not the pattern's.
10. **One retake for legibility,** `panelreg-spec-tests`; `tobitreg-me-compare` and `intreg-brackets-table`, about 950 and 990 px wide, are small but readable and stay.
11. **The quick starts' choices:** read first, the Coefficients table and then the marginal effects on the statistic that answers the question (11, 12), the Bound Summary and then Coefficients (13), Coefficients and then Specification Tests (14); the options often changed as each lists.
12. **The codes listed:** `no_slopes` and `wald_unavailable_rank` for the Tobit family, which reach it through the shared model test; `term_test_unavailable` for the Tobit family and Panel; `ihs_outcome_poisson` for Panel; the layer codes `interval_fit` and `aux_error` with the layer's text.
13. **The lengths,** about 13,200 to 16,500 words, above the 10,000 to 12,000 target, from each analysis's own options and, in Chapter 14, the five estimators and their tests.
14. **`peq()`** added to `R/format.R` for "p = .011" in running text, used in D3c's chapters only.
15. **A level-4 subsection** in Chapter 13 for **Limits for the other effects**, so that the quick start and the text can link to it.

## 21. D3d result (2026-12-07)

D3d ran from 8:58 AM to 10:12 AM on 2026-12-07, by the clock, and stopped before its commit for the owner's review. jamovi and Stata were not used.

### 21.1 Preflight

jamovi closed; one Claude Code session (the other Claude processes were the desktop app); `dev-1.5` and `origin/dev-1.5` at `f9ad60d…`; the tree clean; `render.ps1` rendered D3c's book in about 4 minutes, veraPDF UA-1 PASSED, stderr empty.

### 21.2 The chapters

| Chapter | Words | Worked examples, and what their check chunks use | Shots (crop) | To come |
|---|---|---|---|---|
| 15 Interactions, squares, logs and IHS | 4,602 | `y` on `x1`, `x2`, `f1` with `x1` × `f1`; with `x2`² (average effects, turning point); with asinh(`x1`); the IHS outcome with its Elasticities and Units Check; the log of `x1` refused (base R: `lm.fit()`, HC1 by hand, Bellemare and Wichman's formulas) | `terms-interaction`, `terms-square`, `terms-transformations`, `terms-units-check` | none |
| 16 Margins, marginal effects and elasticities | 3,820 | the logit of Chapter 5 with every summary (`r_binreg_logit_oim`; `r_diag_elas` and `r_diag_grids`, spec bundled); its elasticities at the means; the logit with `x1` × `x2` and effects at −1, 0, 1 (base R: `glm()`) | `margins-section`, `margins-conditional`, `margins-elasticities` | none |
| 17 Standard errors and weights | 2,775 | `y` on `x1`, `x2`, `f1` under the four standard errors and weighted under two (`r_ols_classical`, `_hc1`, `_hc3`, `_cluster`, `_pw_hc1`, `_pw_cluster`); the logit under three (`r_binreg_logit_oim`, `_robust`, `_cluster`) | `se-choices` | none |
| 18 Diagnostics | 2,901 | Linear Regression's tests (`r_diag_ols`, spec bundled); Binary Regression's ROC area, Hosmer–Lemeshow and link test (`r_diag_binreg`, spec bundled) | `diagnostics-section` | none |
| 19 Plots | 1,699 | the margins plot of `x1`, averaged and at the means, and the effect plot of `x1` across `x2` (`r_diag_grids`, spec bundled); the effect plot with `x1` × `x2` (base R) | `plots-margins`, `plots-effect`, `plots-resize` | none |
| 20 Saving values | 1,236 | `ols_fit()`'s `fitted`, `residuals` and `positions`, with two rows missing (`r_ols_hc1`'s coefficients) | `save-section`, `save-columns` | none |
| 21 Opening plotted values | 747 | the margins plot's values; the call with `mpOpen = TRUE` and its Notice (`r_diag_grids`) | `plotted-values-button`, `plotted-values-window` | none |
| 22 Syntax mode and R | 2,579 | the README's example from the CSV copy (`r_binreg_logit_oim`); `factor()`; `decomposeFormula()`; `binreg_fit()`; four comparisons with base R | `syntax-menu` (own caption), `syntax-call` | none |
| 23 jamovi's formula syntax | 2,014 | eight recipes on the household panel and the OLS data, recomputed in R (`examples/formula.R`) | `formula-compute`, `formula-transform`, `formula-filter`, `formula-functions` | none |
| 24 Messages | 19,987 | generated: 198 entries | none | none |
| A How to cite | 344 | the citation from `DESCRIPTION` and `jamovi/0000.yaml` | none | none |
| B How the results were checked | 1,195 | counts from `SHA256SUMS`, the comparison and indicator files, `tests/` and `uitest/` | none | none |
| C Correspondence with Stata | 2,245 | counts from `SHA256SUMS` and `validation/*.do`; the statement and notice from `.github/README.md` | none | none |
| D Changes by edition | 191 | the edition from `rm-edition` | none | none |
| License | 333 | none | none | none |

Part III's chapters run from about 750 to 4,600 words, below the suggested 3,000 to 7,000 for Chapters 17 to 22: each says what its feature needs across the analyses without repeating the analysis chapters, which explain every option in full (Section 21.7, choice 11).

Words are counted in the rendered page's main column, as at D3b and D3c. Every number is computed at build time; every worked example ends with a check chunk.

### 21.3 The open items

1. **The outcome-transformation text** is two shared entries, `outcome-transform` and `tbl-transform` (literal blocks, since they hold lists; slot `transform_sec`; the table's statistic is the slot `stat`), used by Chapters 4 and 14. Chapter 4's rendered text is unchanged, word for word. Chapter 14's changes in two places: its Log sentence takes Chapter 4's wording ("Every row used must have $y$ above 0. A zero or negative value stops …" for "…, and a zero or negative value stops …"), and its Percentage Effects columns read "$t$ (or $z$ under random effects)" for "$t$ (or $z$)".
2. **The two empty explanations** are written: `base_level_not_found` (raised only by `mnreg_fit()` called from R; jamovi and `mnreg()` use the default base outcome with a Notice) and `constraint_test_wald_weights` (a note of `ordreg_fit()` that jamovi does not show, since the Wald test's footnote already says it). 198 of 198 codes are explained.
3. **Links to Part III.** The analysis chapters' 16 references to Chapters 15 to 23 (Chapter 13's to Chapter 23 included) and three explanations' references to Chapters 15 and 22 are `@sec-` links, which render as "Chapter N" in both formats, so the wording is unchanged; each still reads as an optional pointer ("Chapter 17 compares the choices across the analyses"). The Preface's references to Chapters 23 to 25 are links too. Its references to the appendices stay plain: the web book renders a link to an appendix from the Preface with the appendix's title, which would have named Stata.
4. **Numbered equations:** no chapter needed one, so the equations stay unnumbered and `filters/math-alt.lua` is unchanged.

### 21.4 What else changed in `manual/`

- **`R/messages.R`:** `rm_message_shown()` gains `shorten` (default `TRUE`, so the analysis chapters are unchanged); Chapter 24's `rm_msg_listings()`, `rm_message_full()` and `rm_messages_catalog()`. **`R/cite.R`** (new): `rm_citation()` and the author formats.
- **`examples/`:** nine new files (`terms`, `margins`, `se`, `diag`, `plots`, `saving`, `plotted`, `syntax`, `formula`); `saving` and `syntax` hold their code as text, shown and run.
- **`options/shared.yaml`:** two entries and one slot (69 entries, 46 slots).
- **`messages/explanations.yaml`:** the two explanations; three references made links; and **one explanation corrected**: the note `dep_constant` said that Linear and Panel Regression do not reject a constant outcome, but Panel Regression rejects it (`R/panelreg_fit.R`, line 213), as D3c had found for the rejection's explanation. It now names Linear Regression only, which changes that entry of Chapter 4. Applied through D3b's patch tool after a byte-identical round trip.
- **`shots.yaml`:** 21 crop lines, nothing else: the 20 Part III and IV shots and `syntax-menu`'s tightened once.
- **`index.qmd`:** three links (Chapters 23 to 25). **`coverage.csv`:** unchanged.

### 21.5 Where the outline, the prompt and the module disagreed

- **No committed reference covers a model with terms on the bundled data,** so Chapters 15, 16 and 19's examples with terms are checked against base R (Section 16, "Rules added in D3d").
- **jamovi's documentation names `IFMISSING`,** not `IFMISS`.
- **The `syntax-menu` caption** placed syntax mode in the ☰ menu at the top left; the image shows the application menu at the top right. Chapter 22 passes its own caption.
- **Appendix C's headings** named Stata in the PDF's table of contents; three became "The commands behind each analysis", "Where raidermetrics follows and where it differs" and "The comparisons", so that the contents name Stata only in the appendix's own entry.
- **The note `dep_constant`'s explanation** (above).

### 21.6 The checks

- **Render:** web and PDF, veraPDF UA-1 **PASSED**, stderr empty; 537 pages, tagged; SHA-256 `bb710dbf…` (the review copy, `jamovi_dev\d3d_work\review\raidermetrics_D3d.pdf`). The book rendered seven times; the last three only for the Preface's appendix references, Appendix C's headings and the statement's apostrophes.
- **Web:** the Preface, Chapters 1 to 25, the appendices and the License page make 0 requests to another host (the console 404 on the first page is the browser's `/favicon.ico`), and have 70 images, 0 without alt text, and 0 broken internal links; every page is 1,280 px wide. Chapter 24's 715 links to the analysis chapters' entries resolve.
- **Figure numbers:** equal in both formats, 1.1 to 23.4 (70 figures).
- **Coverage:** `options_map.R --check` exits 0 for all eleven analyses; `coverage.csv` byte-identical.
- **Check chunks:** every one passes, within a relative $10^{-6}$ of its reference or base-R computation, with every claim about a shape, an order or a sign checked; two of D3d's first readings were wrong and were rewritten from the numbers: Chapter 17's robust and classical standard errors, caught by its check, and its logit's clustered ones, caught before the check ran.
- **Explanations:** 198 of 198; Chapter 24 has 198 entries, one per catalog key; all 194 distinct anchors of the analysis chapters have an entry there.
- **The Stata word scan:** outside `c-stata.qmd`, the word occurs only in the navigation's entry for Appendix C (`_quarto.yml`, the generated `_pdf.qmd`, the PDF's contents line), and 0 times in the main text of any other page. Appendix C's independence statement and trademark notice equal `.github/README.md`'s, character for character, in the source (checked at build, also against CLAUDE.md) and in the rendered page and PDF.
- **The writing standard:** no "significant" as a verdict and no causal verb in the new text (one phrasing, "Higher values of `x2` lower the predicted probabilities", became "go with lower"); 72 mid-sentence semicolons became sentence breaks or "and" clauses, list separators and citation separators kept.
- **The files:** `git diff --name-only f9ad60d` and the new files are all on the prompt's list; no `temp/`.

### 21.7 Choices a careful reader could have made differently

*Note (2026-12-07):* the owner accepted all seventeen (Section 10.8).

1. **Examples with terms checked against base R,** since no committed reference covers them on the bundled data, rather than run on the simulated terms data, which is not bundled.
2. **Chapter 15 uses one model per term,** matching D2's four shots, rather than one model with the product, the square and the IHS together.
3. **Chapter 16 adds the main-effects logit's conditional effects,** to show that the effect on the probability changes with `x2` without a product, beside the model with `x1` × `x2`.
4. **Chapter 22's comparison with R's defaults** is five tables by topic, in words, without the README's numbers, and four comparisons run at build with R alone; the tables' other entries rest on the README's recorded checks.
5. **Chapter 24 shows each message's code,** which the analysis chapters hide (the owner's decision 1 on D3a, choice 5, for the analysis chapters), since an estimator called from R returns codes; it shows each message in full, not shortened, as the prompt asks.
6. **Chapter 24's grouping:** a code listed by two or more families of analyses (Poisson and Negative Binomial one family; Tobit, Truncated and Interval another) goes under its topic, the topic its listings name most often; the others under their analysis or family; the two unlisted codes in a section of their own. A code that is both a rejection and a note has two entries, the second's anchor with its kind.
7. **The two new explanations** show the R condition's message (`base_level_not_found`) and the note's code (`constraint_test_wald_weights`) as their wording, with the layer's behavior in the explanation; Chapter 24 marks the first "(Stops the analysis.)", which holds only for `mnreg_fit()`, and the explanation says so.
8. **Appendix C's text** reads the statement and the notice from `.github/README.md` at build, with the apostrophes kept straight, rather than typing them; its ids are `sec-correspondence` and `sec-corr-*`, and three of its headings no longer name Stata, so that the PDF's contents name it only in the appendix's entry.
9. **Appendix B's counting rule:** a value is judged when its file gives a verdict (a pass flag, a status, or an agreement) and does not mark it reported; the counts are of rows, not the README's per-pipeline "values".
10. **Seven retakes for legibility,** for crops of 1,180 to 1,245 px; crops of about 1,000 to 1,050 px and the plots' kept.
11. **The lengths of Chapters 17 to 22,** about 750 to 2,900 words, below the suggested 3,000 to 7,000.
12. **Links:** Chapter 13's reference to Chapter 23 and the Preface's to Chapters 23 to 25 made links too, though item 3 names Chapters 15 to 22; the Preface's appendix references left plain.
13. **The outcome-transformation entry** takes Chapter 4's wording, and Chapter 14's statistic becomes the chapter's `stat` slot, "$t$ (or $z$ under random effects)".
14. **The `dep_constant` note's explanation corrected,** an explanation Chapter 4 uses, since it misstated Panel Regression's behavior.
15. **Appendix A** prints the planned Pages address (`https://djlacombettu.github.io/raidermetrics/`) for the manual, not yet live, and "DOI: not yet assigned" until `CITATION.cff` holds one.
16. **Appendix D** keeps its list of editions in the appendix, the current entry taking its version from `rm-edition`, rather than in a separate file.
17. **Chapter 23's sources** were read by a read-only agent (standing rule 11), which reported their facts and their license line; the chapter is written from that report, and its functions are on the on-screen list for the retake run.

### 21.8 The owner's fix, and the render after it (2026-12-07)

- **The fix** (Section 10.8, decision 2): "Appendix B (@sec-checking)" in Chapter 17 and Appendix C, and "Appendix C (@sec-correspondence)" in Appendix B, each printed the appendix's name twice; each now keeps the link alone. A search of the rendered text of every web page and of the PDF, for a chapter, appendix or section name followed by the same name in parentheses, found those three and nothing else, and finds none after the fix. Appendix C's "Appendix B (@sec-checking-rule)" renders as "Appendix B (Section B.2)" and stays.
- **The render after it** (10:53 to 10:58 AM): web and PDF, veraPDF UA-1 **PASSED**, stderr empty; 537 pages, tagged; SHA-256 `6df23d5f…`. Every page: 0 requests to another host, 70 images with alt text, 0 broken internal links, 1,280 px wide; figure numbers equal in both formats, 1.1 to 23.4; the word Stata outside Appendix C only in the contents' entry for it; the statement and the notice equal to `.github/README.md`'s.

## 22. D3e result (2026-12-07)

D3e ran from 11:06 AM to the report on 2026-12-07, by the clock, and stopped before its commit for the owner's review. jamovi 2.7.41 was used, with `main`'s 1.4.1 build as installed at D1 (`Built` 2026-12-06 19:51:07 UTC); Stata was not used.

### 22.1 Preflight and preparation

- **Preflight:** jamovi closed; one Claude Code session (the other Claude processes were the desktop app); `dev-1.5` and `origin/dev-1.5` at `9e551cb…`; the tree clean; `render.ps1` rendered D3d's book (11:07 to 11:13 AM), veraPDF UA-1 PASSED, stderr empty.
- **The owner's two decisions** (Section 10.9): the second shot of each legibility split is inserted in the chapter beside the first; `nbreg-score-test` is dropped.
- **The driver** (`uitest/manual_shots.mjs`; `run.mjs`, `lib/`, the item files and `expected.R` unchanged):
  - **`widen_results`, a new step.** Hiding the options panel does not widen the results: the pane stays about 664 of 1,280 px, so a wide table stays cut off at its edge. The step drags the window splitter (`div.silky-splitpanel-splitter`, "Window Splitter") to the window's left edge, and waits until the results pane is wider than 1,000 px. jamovi keeps no splitter position between launches (its `settings.json` is unchanged by it), so the next shot opens with the usual layout.
  - **The option guard before `hide_panel`.** A shot that hides the panel now has its radio buttons, checkboxes, text boxes and select boxes read back just before the panel is hidden, once the results have settled; D2's driver skipped the guard for such shots.
  - **`--quickstart <folder>`, a mode** that carries out each quick start's minimum steps (Section 22.4).
- **The shot list** (`shots.yaml`, validated against `shots.schema.json`: 110 shots, 0 errors, no duplicate ids): 23 new shots for the pending calls; for each of the 17 legibility splits a second shot, `<id>-results` (or `ols-panel-se`, `poissonreg-summary`, `nbreg-summary`), the panel half keeping its id; `ordreg-marginal-results`, added under the rule for a cut-off table (Section 22.2); `fracreg-results` rescrolled; `nbreg-score-test` removed with its PNG and JSON; the caption and alt fixes; and a crop for every new shot.
- **The panel halves of 13 splits keep their PNG** (`ols-clustered`, `ols-diagnostics`, `binreg-classification`, `ordreg-vary`, `poissonreg-zi`, `panelreg-spec-tests` and the seven of D3d): D2's image already showed the panel view the split asks for, so only the crop was narrowed to the panel, the results marker dropped and the caption and alt text rewritten for the panel. `poissonreg-panel`, `nbreg-panel` and `ols-panel` are unchanged; their second shots are new.
- **The trial** (Part 1.4, over RDP after the console session, found locked at 12:59 PM, was unlocked by the owner's RDP connection at 1:05 PM): `tobitreg-marginal`, `ordreg-vary-results` and `nbreg-margins-plot`, all taken, each opened with its markers drawn; the quick-start mode on Tobit Regression; and the on-screen checks probe, revised four times. The trial moved the Tobit family's elasticity marker 8 px up, off the window's bottom edge.
- **`%APPDATA%\jamovi`** was snapshotted at 12:48 PM, before the first launch (the splitter probe, then the trial), not at the console step, since the snapshot must precede every launch; the settings check passed then, at the console step and after the restore.

### 22.2 The run

| Run | Times | Shots | Result |
|---|---|---|---|
| 1 | 1:26 PM to 1:47 PM | 41 | 39 taken; 2 failed twice, each a marker outside the window: `nbreg-ziscore` (the option below the view with the panel scrolled to the section) and `intreg-marginal` (its limits push the elasticities below the view) |
| 2 | 1:55 PM to 1:57 PM | 4 | 4 taken: the two, redesigned (`nbreg-ziscore` scrolled to its option; `intreg-marginal` without the elasticity marker); `poissonreg-zi-results` rescrolled; `ordreg-marginal-results` |

- **In all:** 42 PNGs taken (41 new, `fracreg-results` retaken), every one 1600 × 1000 at display scale 1.25; **110 PNGs, 110 distinct SHA-256 values**; the 68 PNGs not retaken byte-identical to `9e551cb`'s. 0 privacy hits from the driver's text scan, 0 page errors, 0 session-helper gaps, in both runs.
- **The review** (every new PNG opened with its boxes and markers drawn, and every new, retaken or re-cropped shot again as rendered, 55 images): what each shows is in its alt text. Corrected from the images:
  - `ordreg-marginal`: the Average Marginal Effects table is wider than the results pane, its last column cut off, so `ordreg-marginal-results` shows it widened (the owner's rule, Section 10.3);
  - `poissonreg-zi-results`: the Coefficients table, with its long footnotes, left only the Zero Inflation table's first row in view; it is retaken scrolled to the Zero Inflation table, so the Coefficients table with its Equation column is in no shot;
  - `ols-diagnostics-results` shows the Heteroskedasticity Tests table and the Normal Q-Q plot: the residual plot, the table and the Q-Q plot do not fit in one window (two plots of 427 px and the table), and the Q-Q plot was the reason for the retake;
  - alt texts: the margins plots of Ordered and Multinomial Regression have no confidence band (off by default there, as the chapters say); the classification statistics include the predictive values; Panel Regression's Average Marginal Effects mark educ_yrs and region omitted; the Tobit family's panels show only the first elasticity checkboxes; `ols-panel-se`, `nbreg-zi-results`, `nbreg-ziscore`;
  - crops: ten corrected after the render, six to keep the first marker's ring inside, four re-cropped panel views that cut a control or a label.
- **What the window still cuts:** the Marginal Effects section of the Tobit family is taller than the panel's view, so their `-marginal` shots show the first one or two elasticity checkboxes, and Interval Regression's none (its alt text says so).
- **The `-marginal` and margins-plot shots** are each one shot spanning the panel and the results, as Section 15 specifies, with crops 1,170 to 1,270 px wide; at the text width their tables are small, as D3d found for Part III's window-wide shots (Section 22.6, choice 6).

### 22.3 The on-screen checks

The probe (`d3e_work\tools\checks.mjs`, outside the repository, `uitest/lib` unchanged) ran on the console from 1:50 PM to 1:54 PM, and one added check (`c23_rowfuns`) at 1:59 PM. Each check launched jamovi fresh, read the page and kept a screenshot (not committed); the computed values were compared in R with the bundled `sim_panel`.

| Chapter | Claim | Outcome | How |
|---|---|---|---|
| 15 | A term is removed by selecting it in Model Terms and moving it with the arrow, which points back toward Predictors while a term is selected | **Confirmed** | With x2 selected in Model Terms the upper button reads "Remove x2 from Model Terms" and points left; a click removes x2, which stays in Predictors |
| 15 | A square is added with the upper arrow as well as with Main Effects in the lower button's menu | **Confirmed** | x2's power box at 2 and the upper button ("Add items to Model Terms") add x2² to Model Terms and to the Coefficients table; the Main Effects route is the UI suite's own `square()` |
| 15 | The power box keeps its value after a square is added | **Confirmed** | It reads 2 after the square is added |
| 19 | A selected plot is resized by dragging its bottom-right corner | **Confirmed** | Clicked, the plot shows a dashed border and a resize grip (CSS `resize: both` on the image); a drag from the corner took it from 500 × 400 to 620 × 440 px, and jamovi redrew it |
| 21 | The new window's data set can be exported from its own main menu | **Confirmed** | The Plotted values window's main menu lists Export, with PDF, HTML, jamovi template, CSV, ODS, Excel and LaTeX bundle |
| 22 | Syntax mode is under Results in the application menu, opened with the three vertical dots at the top right | **Confirmed** | The menu button (`jmv-appmenu`, "Preferences") at x 1,250 to 1,274 of the 1,280-px window; Syntax mode under Results |
| 22 | The R call can be selected and copied like any text in the results | **Contradicted** (D3g) | The call cannot be selected (CSS `user-select: none`; a triple click selects nothing). It is copied by jamovi: after a click on it, Ctrl+C put the whole call on the clipboard, and the right-click menu's copy items include Syntax |
| 23 | Every function named exists in the fx list with the arguments shown | **Contradicted for IFMISSING** (D3g); the rest confirmed | jamovi 2.7.41 has no IFMISSING ("Function IFMISSING() does not exist"); its function is `IFMISS( variable, value, else )`, and `IFMISS(income_k, 0, income_k)` evaluates. The other 53 named functions are in the list, with the arguments the chapter uses (`group_by=0` on the column functions and on Z, SCALE and ABSZ; `OFFSET( variable, integer )`; `IF( expression, value, else )`). MIN and MAX show one argument in the list but work across a row (`MIN(income_k, debt_ratio)` evaluated) |
| 23 | The table "Groups of jamovi's formula functions" | **Contradicted** (D3g) | jamovi's list has eight groups, Math, Statistical, Logical, Text, Date / Time, Reference, Misc and Simulation; the table has nine, splitting Statistical into "Statistical" and "Statistical, by column", and names "Date and time" and "Miscellaneous". The list also holds ABSIQR, MAXABSIQR and MAXABSZ, which the table, of the "most useful members", leaves out |
| 23 | `VMEAN(income_k, group_by = household)` gives the household's mean | **Confirmed** | Ten rows equal to R's household means |
| 23 | `RANK()` ranks from the smallest value up | **Confirmed** | Ten rows equal to R's ascending ranks |
| 23 | `VSTDEV` and `Z` use the sample standard deviation | **Confirmed** | VSTDEV 13.773 = R's `sd()`, not 13.766, the population value; Z equal to R's |
| 23 | Several active filters keep only the rows that pass all of them | **Not checkable** | A second filter is created with the editor's plus sign ("Add new filter", Filter 2 beside Filter 1), but the probe could not type its formula: its box lies outside the editor's view, and the focus stays in the data grid |
| 23 | Excluded rows are greyed out | **Confirmed** | Screenshot: the filtered rows' text grey, with a cross in the Filter 1 column |
| 23 | The Transform button with several columns selected makes one transformed variable per column | **Confirmed** | income_k and debt_ratio selected: two new columns, income_k (2) and debt_ratio (2) |
| 23 | The transform menu's Create New Transform… | **Confirmed** | The "using transform" menu lists Create New Transform... |
| 23 | `==`, `and`, `or` | **Confirmed** | `IF(year == 2021 and income_k > 50, 1, 0)` and `IF(year == 2021 or year == 2022, 1, 0)` equal R's on ten rows |
| 23 | `OFFSET` shifts across units | **Confirmed** (added check) | `OFFSET(income_k, 1)`: row 1 empty, each row the one before, household 2's first row holding household 1's last value |

### 22.4 The quick starts in jamovi

The driver's `--quickstart` mode (1:47 PM to 1:50 PM, on the console) reads each quick start through the manual's own helper (`R/quickstart.R`), opens the analysis from **Analyses** > **Econometrics** > its title, carries out its minimum steps with the chapter's worked-example variables (the boxes each step names; Tobit's upper limit at 15, Truncated's lower limit at 250; Interval's bounds in two variables), and requires that every box and checkbox used is named in bold in the quick start's steps, the results show no error, and the Coefficients table and the table the quick start says to read first have rows. **11 of 11 passed:**

| Analysis | Tables checked (rows) | Notices |
|---|---|---|
| Linear | Coefficients (5) | 0 |
| Binary | Coefficients (5), Average Marginal Effects (4) | 0 |
| Ordered | Coefficients (4), Average Marginal Effects (20) | 0 |
| Multinomial | Coefficients (15), Average Marginal Effects (16) | 0 |
| Fractional | Coefficients (5), Average Marginal Effects (4) | 0 |
| Poisson | Coefficients (5), Incidence-Rate Ratios (5) | 0 |
| Negative Binomial | Coefficients (5), Dispersion (2) | 0 |
| Tobit | Coefficients (5) | 0 |
| Truncated | Coefficients (5) | 0 |
| Interval | Coefficients (5), Bound Summary (4) | 0 |
| Panel | Coefficients (9) | 2 (the F test's and the time-invariant variables', as in `panelreg-panel`) |

### 22.5 The chapters, the render and the checks

- **The chapters** changed only as Part 4 allows: the 23 `rm_shot_pending()` calls became `rm_shot()`; the second shot of each of the 18 splits (`ordreg-marginal` with them) got its `rm_shot()` call right after the first's, in the same chunk; the five overrides `shots.yaml` now carries were removed (`first-library` and `syntax-menu`'s captions, `plots-margins` in Chapters 5 and 19 and `fracreg-margins-plot`'s alt texts). No pending shot remains, and no wording changed.
- **The render** (render2, 2:10 to 2:15 PM, after the crops corrected from render1's review): web and PDF, veraPDF UA-1 PASSED, stderr empty; 569 pages, tagged; SHA-256 `3711fdc2…` (the review copy, `jamovi_dev\d3e_work\review\raidermetrics_D3e.pdf`). Every web page: 0 requests to another host (the index's console 404 is the browser's `/favicon.ico`), 111 images (110 shots, `plots-margins` in Chapters 5 and 19), 0 without alt text, 0 broken internal links, 1,280 px wide. Figure numbers equal in both formats, 1.1 to 23.4 (111 figures). `options_map.R --check` exits 0 for all eleven, and `coverage.csv` is unchanged; every check chunk passes.
- **The session:** `hold_awake.ps1` ran from 1:00 PM (the console locked until the owner's RDP connection at 1:05 PM); the `tscon` move was confirmed at 1:26:06 PM, and every one of the 420 rows from then to the stop at 2:01:14 PM shows session 1, Console, Active, `Default`, LogonUI `False`, the largest gap 6 s. `%APPDATA%\jamovi` restored identical (1,579 files, `modulesChanged` empty) and the settings check passed after it. "D3e CONSOLE DONE" at 2:01 PM.

### 22.6 Choices a careful reader could have made differently

*Note (2026-12-07):* the owner accepted all ten (Section 10.10).

1. **The split shots' second calls inserted in the chapters** beside the first (the owner's decision in D3e, Section 10.9), including `poissonreg-summary` and `nbreg-summary` in the options-panel sections and `ols-panel-se` after `ols-panel`.
2. **13 panel halves kept as D2 took them,** their crop, markers and alt narrowed, rather than retaken.
3. **"With the panel hidden" made "hidden and widened"** with the new `widen_results` step, since hiding alone leaves the results at their width.
4. **`ols-diagnostics-results` without the residual plot,** and **`poissonreg-zi-results` without the Coefficients table,** since neither split's three or two parts fit in the window.
5. **`ordreg-marginal-results` added** under the rule for cut-off tables; the other `-marginal` shots' tables fit their pane.
6. **The `-marginal` and margins-plot shots kept as single two-pane shots,** as Section 15 specifies, with crops 1,170 to 1,270 px wide; for D3f and D3g to judge their legibility.
7. **Interval Regression's `-marginal` shot without its elasticity marker,** and the Tobit family's elasticity markers moved 8 px up.
8. **The quick starts' minimum steps only:** Poisson and Negative Binomial without the exposure of the worked example, since the minimum steps do not name it.
9. **The on-screen checks in a probe outside the repository,** and one check added (`c23_rowfuns`) to settle MIN, MAX, IFMISS and OFFSET.
10. **The snapshot taken before the trial,** at 12:48 PM, rather than at the console step.

### 22.7 For D3g

The contradictions of Section 22.3, moved from Section 15's list:
1. **Chapter 23, IFMISSING:** jamovi 2.7.41 has `IFMISS( variable, value, else )`; IFMISSING does not exist. The table's Logical group and the bullet `IFMISSING(income_k, 0, income_k)` name it.
2. **Chapter 23, the groups of functions:** jamovi's eight groups and their names (Section 22.3).
3. **Chapter 22, copying the call:** the call cannot be selected as text; it is copied by jamovi (a click and Ctrl+C, or the right-click menu).
4. **Chapter 23, several filters:** not checkable by the probe; the claim rests on jamovi's documentation.
5. **Results shots in options-panel sections** (the owner, Section 10.10): the second shots that show results, inserted beside their panel shot, move to the results section that reads their table: `ols-clustered-results` and `ols-diagnostics-results` (Chapter 4), `binreg-classification-results` (Chapter 5), `ordreg-vary-results` and `ordreg-marginal-results` (Chapter 6), `poissonreg-summary` and `poissonreg-zi-results` (Chapter 9), `nbreg-summary` and `nbreg-zi-results` (Chapter 10). Panel Regression's `panelreg-spec-tests-results` is already in its results section, and Part III's chapters have no options-panel section.

## 23. D3f result (2026-12-07)

D3f, the independent audit of the manual (Section 8), ran from 2:39 PM to 3:04 PM on 2026-12-07 by the clock, on `b8f1407` (D3e), in a separate clone (`jamovi_dev\d3f_work\raidermetrics`), writing none of the manual and committing nothing. Its report is `jamovi_dev\reports\2026-12-07_1504_D3f.md`, and its findings `jamovi_dev\d3f_work\findings.csv`, one row per finding.

### 23.1 The method

- **The render:** `render.ps1`, both formats, Quarto 1.11.9 and veraPDF 1.28.2 (PDF/UA-1 PASSED); 569 pages, 31 web pages, 110 SVG figures.
- **Fourteen read-only helpers,** each briefed alike: A (the shared catalog), B1 and B2 (the explanations, in two halves), C (the Preface, Part I, the quick starts, Chapters 24 and 25), D (Chapters 4 and 5), E (6 to 8), F (9 and 10), G (11 to 13), H (14), I (15 to 18), J (19 to 22), K (23, the appendices, the License), L1 and L2 (the screenshots). They ran the analyses through their R functions with `pkgload::load_all()` on the bundled data; jamovi was not used, so the panel's live behavior was read from the YAML and the JavaScript.
- **The main session's own checks:** every internal link (1,093, all landing where their text promises; 14 external, not fetched), the Stata and personal-information rules, alt text and em dashes in both formats, the PDF's layout (margins, headings at a page's foot, figures with their marker lists, near-empty pages), the two-pane shots' legibility at 100% (Section 23.3), and spelling with hunspell en_US (229 unknown words read by eye).
- **The claims ledger:** about 4,500 claims checked (a default, a condition, a column, a footnote's trigger, a message's cause, a number against its table, a caption, alt text or marker against its image). The appendices' counts were recounted independently and agree with the rendered text.
- **Merging:** 51 reports by different auditors that shared one cause became locations of one finding. A module defect recorded inside a lower-severity manual finding was given its own S1 record (the "-module" helper ids).

### 23.2 The findings

| Severity | What | Findings |
|---|---|---|
| S1 | Wrong facts about the module (20 marked as possible module defects) | 58 |
| S2 | Wrong or misleading statistics | 51 |
| S3 | Inconsistencies, wrong references, broken rules | 81 |
| S4 | Screenshots | 21 |
| S5 | Language and layout | 20 |
| | **In all** | **231** |

By confidence: 126 certain, 83 likely, 19 "owner" (the owner's judgment), and 3 mixed.

### 23.3 The two-pane shots

At 100%, the PDF prints the 1,170 to 1,270 px crops of the two-pane shots at 0.45 to 0.49 of jamovi's size (its 12 px results text at about 4.3 to 4.7 pt); the web, at 0.63 to 0.68. The audit's list for a widened results shot in the 1.5.0 retake: the ten `-marginal` shots of Linear, Binary, Multinomial, Fractional, Poisson, Negative Binomial, Tobit, Truncated, Interval and Panel Regression, and `ordreg-margins-plot` and `mnreg-margins-plot` (Section 24.5).

### 23.4 What it could not check

jamovi itself (about 30 claims on the panel's live behavior; three findings rest on such inferences: C-14, L2-12 and K-2); jamovi's documentation, for close paraphrase (K-4, K-5); external links; the web book's accessibility check (axe); the validation references and Monte Carlo scripts (not rerun); the implementation of each test beyond what the text claims; the Breusch–Pagan boundary rule, for want of a data set that triggers it (H-21).

## 24. D3g result (2026-12-07)

D3g ran from 3:21 PM to the report on 2026-12-07, by the clock, on `dev-1.5` from `b8f1407`, and stopped before its commit for the owner's review. jamovi and Stata were not used. Its work files are in `jamovi_dev\d3g_work\`: `resolution.csv` (one row per finding), `verify\` (the verification), `changes.log` (every edit, by finding) and `tools\` (the scripts that made the edits).

### 24.1 The method

- **Preflight:** jamovi closed; one Claude Code session on the clone (the other Claude processes were the desktop app); `dev-1.5` and `origin/dev-1.5` at `b8f1407…`; the tree clean. The first render stopped when Quarto could not write the intermediate `chapters/14-panelreg.html` (os error 1224, the file held open by a verifier's search); the rerun, after the verifiers ended, passed, veraPDF UA-1 PASSED.
- **Verification before any fix:** nine read-only helper agents, one per group of the audit's own helpers (A and M; B1; B2; C and D; E and F; G and H; I; J and K; L1 and L2), each briefed to check its findings adversarially against `R/`, `jamovi/*.yaml`, the specifications and, where reading was not enough, a run of the module through `pkgload::load_all()`, and to give a verdict (holds, partly, does not hold, owner, needs jamovi), a module verdict for every module finding, and a word-level fix. Their files are `verify\b*.md`. The main session read every verdict before fixing, and checked several itself: the footnotes of Linear and Panel Regression's effect tables (a run), jamovi 2.7.41's function groups (its installed client, `main-BVyb4k5N.js`), and Pagan and Vella's citation (RePEc).
- **The fixes,** by cause and severity: S1 and S2, a render, then S3, S4 and S5 with D3e's items, a render. The explanations were edited by key in R and written back in the generator's own format (a round trip of the unchanged file was byte-identical); the other files by exact replacements that must each match once.

### 24.2 The resolutions

| Severity | Fixed | Rejected | Owner | Module | In all |
|---|---|---|---|---|---|
| S1 | 37 | 0 | 1 | 20 | 58 |
| S2 | 45 | 0 | 6 | 0 | 51 |
| S3 | 72 | 1 | 8 | 0 | 81 |
| S4 | 19 | 0 | 2 | 0 | 21 |
| S5 | 16 | 1 | 3 | 0 | 20 |
| **In all** | **189** | **2** | **20** | **20** | **231** |

No S1 or S2 finding was rejected, so the stop for an audit that needs rechecking (more than a quarter rejected) did not apply. For every module finding the manual now describes the module as it is, except S1-35 and S1-43, whose wording waits for the owner's decision (Section 24.5).

**Rejected:**
- **D3f-S3-02** (Chapter 1's links and per-series files point to private repositories): the manual describes the state at its own release, when Section 7 makes both repositories public; the tag follows the version (`01-installing.qmd`, `rel <- paste0("release-", rm_edition)`).
- **D3f-S5-06** (the zero-inflated tables' decimals look inconsistent): `jmv_col()` (`R/format.R`) gives each column the decimals that show its smallest value to three significant digits, as jamovi does; the raw screenshot `nbreg-zi.png` shows the module's columns formatted the same way.

**Where the verification corrected the audit:**
- **D3f-S1-36 and S2-04:** the audit's fix said the middle categories of an ordered model do not share the turning point. They do: every category's probability is stationary where the linear predictor turns; a middle category's can also turn elsewhere (checked numerically). The new text says so.
- **D3f-S2-01:** the audit's premise that the writing standard asks for "hard to reconcile with" is wrong: Section 12's own example says a test "shows that they are jointly different from zero". It goes to the owner.
- **D3f-S1-01:** besides the catalog, Chapters 9 and 10 said the opposite error ("coefficient times 100"); both are fixed.
- **D3f-S1-28:** jamovi 2.7.41's installed code accepts a column function inside a filter, and refuses a filter that refers to a computed variable using one, the chapter's own workaround. Chapter 23 now says so; the refusal goes to the 1.5.0 on-screen checks.
- **D3f-S3-41:** adding `dep_not_integer`'s rejection to Chapter 9's list broke Section 16's rule of one listing per code (the render stopped); the Notice's entry already explains the zero-inflated stop, so only the sentence that called the message codeless was removed.
- **D3f-S3-68 and S3-77:** the verifiers' wordings named Stata outside Appendix C (an argument value `se_type = "stata"`, and "Stata's padding"); both were reworded.

### 24.3 What changed

- **`manual/messages/explanations.yaml`:** 53 explanations and five `shown` lists; a new field, `stops`, on each of the five layer codes, documented in the file's header and in `generate_catalog.R`, which writes it.
- **`manual/R/messages.R`:** `rm_msg_stops()`, so that a layer code that stops the analysis (`interval_fit`, `inflate_separation_split`) reads "(Stops the analysis.)"; the build stops on a layer code without `stops`. Chapter 24's count of messages that stop the analysis is computed with it: 79, not 77. Panel Regression's specification tests now count as diagnostics in Chapter 24's topics.
- **`manual/options/shared.yaml`:** 29 entries, and seven new slots (`cov_coefs`, `se_rows`, `ame_notes`, `freq_whole`, `plot_whole`, `model_note`, `missing_vars`), each chapter giving its values.
- **The chapters:** every analysis chapter, Part I, Part III, Chapters 22 to 24, the appendices and the Preface. The nine results shots of Section 22.7, item 5, moved to the results subsections that read their tables, each just before the paragraph or table that reads it; no sentence described a split figure as one picture.
- **D3e's other items:** `IFMISS` in Chapter 23; its table of functions with jamovi 2.7.41's eight groups (Math, Statistical, Logical, Text, Date / Time, Reference, Misc, Simulation), the column functions in Statistical, from jamovi's installed client; Chapter 22's sentence on copying the call (a click and Ctrl+C, or the right-click menu); the several-filters sentence of Chapter 23 left as it is (Section 15, on-screen checks).
- **`manual/quickstart.yaml` and `R/quickstart.R`:** the Poisson and Panel quick starts' readings, the Tobit and Truncated "Read first", Interval Regression's defaults; the closed-sections sentence rebuilt so that a checkbox ticked by default that waits for another option is named among the exceptions; Chapter 25's quick starts set at 9 pt in the PDF, the size restored after them.
- **`manual/shots.yaml`:** captions, alt text, marker labels and four crops only (Section 15 lists what needs new images or marker positions).
- **`manual/R/examples.R`, `examples/syntax.R`:** `rm_code()` gains a plain-text fence for Appendix A's BibLaTeX entries; the syntax example prints the estimator's element names.

### 24.4 The module list for 1.5.0

*Decided (2026-12-07):* every item is fixed in 1.5.0, S1-34 and S1-35 included; S1-43 keeps the statistic and adds a Notice (Section 10.11, item 5).

Each with the session's verdict and recommendation; "Manual" names the text that changes when the module does (Section 8's rule).

| Finding | What | Verdict | Recommendation | Manual |
|---|---|---|---|---|
| S1-02 | Linear Regression's AME, MEM and Predictive Margins have no footnotes in a main-effects model, Panel Regression's none at all; no Conditional Marginal Effects table names the standard errors (INTERACTIONS_SPEC.md 6.3, draft footnotes) | Confirmed (run) | Fix in 1.5.0 | `ame_notes` of Chapters 4 and 14; `se-common`; Chapter 3 |
| S1-04 | A factor Moderator with typed values stops with "The model could not be estimated." | Confirmed (run) | Fix: ignore the values with a Notice | `cme`; `bad_argument`, `cme_value_unreadable` |
| S1-06 | `cell_empty` says "No rows used have f = c" when the level has rows and the covariate is 0 in them | Confirmed (run) | Fix the wording | `cell_empty` |
| S1-07 | The Test of the Proportional Odds Constraints is hidden with only Vary across thresholds (terms) | Confirmed (run) | Fix (`visible`, the early return) | Chapter 6, two sentences |
| S1-17 | "significant" (score test), "indicates overdispersion", the incidence-rate ratio footnote | Not a defect (approved wordings) | Reword the first two in 1.5.0 | Chapter 9, Goodness of Fit |
| S1-22 | The link test's "nonzero coefficient" | Not a defect (imprecise) | Optional reword | Chapters 5 and 18 |
| S1-23 | Multinomial's footnote says the base does not change "the tests" | Confirmed, minor | Fix: "the tests across outcomes" | Chapter 7, Coefficients |
| S1-31 | Tobit family's latent-mean footnote "these equal the coefficients" with terms | Confirmed (run) | Fix: only without terms | `lim-me-xb` |
| S1-32 | Blank t and p, no footnote, on differences of exactly 0 | Confirmed, minor | Add the footnote | `cme_note` of Chapters 4 and 14; `lim-cme-scale` |
| S1-34 | Linear Regression's label "Probability Weights (Robust and Clustered SEs only)" though HC3 is refused | Not a defect (PILOT_SPEC.md's label) | Optional relabel | Chapter 3 |
| S1-35 | Shapiro–Wilk's footnote range 4 to 2,000 | Not a defect (DIAGNOSTICS_SPEC.md 3.5) | Owner (with S2-29) | Chapter 18, `sw_range` |
| S1-36 | Ordered Regression's turning-point Notice ("not a turning point of any probability") | Confirmed (math) | Fix the wording | `turning_point_not_monotone`; Chapters 6 and 16 |
| S1-37 | Odds-ratio footnote "the same at every threshold" beside varying terms | Confirmed, minor | Fix | Chapter 6 |
| S1-39 | Ordered Regression's quasi-separation advice "move it to Factors" fails for a split indicator | Confirmed (run) | Qualify the advice | `separation_quasi`, `separation_split_quasi` |
| S1-40 | Truncated Regression's not-unique message speaks of censoring | Confirmed by reading (rare) | Own text | `not_converged` |
| S1-41 | Hausman footnote always blames random effects | Confirmed by reading | Name the failing step | `aux_error` |
| S1-42 | `het_fit_failed` for a rank failure after a converged fit | Confirmed by reading | A rank note | `het_fit_failed` |
| S1-43 | Breusch–Pagan LM set to 0 only when σu is 0, not when the score has the wrong sign; a data set was built where LM is 37 to 112 while Honda's one-sided statistic is −6 to −10.6 | Confirmed (statistical; xttest0's rule) | Owner: a change departs from Stata's `xttest0` and needs a gate | Chapter 14's bullet (option A, the owner's) |
| S1-44 | `no_censored`'s factor √((n − k)/n) holds only against Classical | Confirmed (run) | Reword | `no_censored`, `all_exact` |
| S1-53 | Combining-outcomes footnote omits the free intercept | Confirmed, minor | Fix | Chapter 7, Tests |

Wording points the verification found besides the findings: the effect plot's Notice "the effect … differs from zero" (S2-05); first differences with time effects keep "The intercept is the average change per time step" (S2-33); Panel's Model Fit footnote "the covariates' slopes" under time effects (S3-45); three messages say "Uncheck" where the others say "Tick" (S5-01); a factor at power 2 stops with the generic message (S4-20); Binary Regression's McFadden R² of −2.2e−16 with no slopes (S1-09); `generate_catalog.R` does not count `do.call(rm_reject, …)` among its dynamic calls (S1-03).

*Note (D5a, 2026-12-07), row by row:* every row is fixed in 1.5.0's module, with its manual text, in D5a's commits on `dev-1.5` (Section 25; MODULE_1_5_0_SPEC.md Sections 1 and 2, the W numbers):
- **S1-02:** the footnotes of Linear and Panel Regression's AME, MEM and Predictive Margins, and every CME table's standard-error note (W25 to W28), commit 3.
- **S1-04:** a factor moderator's typed values ignored with a Notice, `moderator_values_ignored` (W29), commit 3.
- **S1-06:** `cell_empty`'s one-factor wordings, its footnote and the margins' text (W1 to W4), commit 2.
- **S1-07:** the constraints table shown with only Vary across thresholds (terms), commit 3.
- **S1-17:** the score test's and Goodness of Fit's footnotes reworded (W5, W6); the incidence-rate-ratio footnote unchanged, as decided, commit 2.
- **S1-22:** the link test's "a small p-value for the square" (W7), commit 2.
- **S1-23:** Multinomial's base footnote (W8, W9), commit 2.
- **S1-31:** the latent-mean and comparison footnotes with declared terms (W10, W11), commit 2.
- **S1-32:** the footnote for differences of exactly 0 (W30), commit 3.
- **S1-34:** Linear Regression's label "Probability Weights (HC1 and Clustered SEs only)" (W12), commit 2.
- **S1-35:** the Shapiro–Wilk footnote's range wording (W13), commit 2.
- **S1-36:** Ordered Regression's turning-point Notice (W14), commit 2.
- **S1-37:** the odds-ratio footnote's exception for varying terms (W15), commit 2.
- **S1-39:** Ordered Regression's quasi-separation advice qualified (W16), commit 2.
- **S1-40:** Truncated Regression's own not-unique message (W17), commit 2.
- **S1-41:** the Hausman footnote names the failing step (W31, W32), commit 3.
- **S1-42:** the rank note `het_rank` (W33), commit 3.
- **S1-43:** the statistic unchanged; the Notice `bp_wrong_sign` (W36), commit 5.
- **S1-44:** `no_censored` and `all_exact` (W18, W19), commit 2.
- **S1-53:** the combining-outcomes footnote (W20), commit 2.
- **The wording points:** S2-05 (W21), S2-33 (W22), S3-45 (W23), S5-01 (W24) and S1-03 (the generator) fixed; S4-20 given its own rejection, `factor_square` (W34), and S1-09's pseudo R² set to 0 with no slopes, both in commit 3.

### 24.5 The owner's decision list

*Decided (2026-12-07):* Section 10.11; applied in Section 24.9.

| Finding | Question | Options | Recommendation |
|---|---|---|---|
| S2-01 | The model test read as "shows that the slopes are jointly different from zero" (Chapters 2, 4 to 8, 14) | (a) "the data are hard to reconcile with slopes that are all zero", the manual's own phrase elsewhere; (b) keep, as Section 12's example sentence | (a), and Section 12's example reworded to match |
| S1-35, S2-29 | Chapter 18 calls 4 to 2,000 rows the approximation's range; the module's algorithm is stated for up to 5,000 | (a) say the footnote's range is a cautious one, the algorithm's own up to 5,000; (b) keep | (a), without naming Stata |
| S1-43 | Breusch–Pagan with a negative within-unit correlation | (A) a sentence in Chapter 14 now; (B) the module change, later | (A) now, (B) for the owner |
| S1-57 | `me_limits_none` in jamovi | (A) add how it arises (statistics ticked, limits then unticked); (B) keep | (A) |
| S2-21 | Conditional effects without a product (Chapter 16) | add "under the logit's curve"; keep | Add |
| S2-35 | "proportional odds" under the probit link | none; "(parallel lines)" | None |
| S2-39 | Clustering inflates the intercept's SE most (Chapter 4) | add a clause on predictors alike within clusters; keep | Add |
| S2-42 | Wooldridge's test reading | "the test says that …"; keep | The first |
| S3-03 | `no_rows` shows its weights wording | the wording without weights; keep | The first |
| S3-06 | "The weight variable may also be a predictor" | needs jamovi: confirm at the 1.5.0 retake, then reword | Confirm first |
| S3-09 | Chapter 23 against jamovi's CC BY-SA documentation | the owner compares the six passages; accept the record | Compare |
| S3-15 | The Poisson and Negative Binomial quick starts' R calls set the exposure | drop it (Section 16: the defaults); keep and say why | Drop |
| S3-17 | Chapter 12 explains itself through Tobit's observed mean | a self-contained clause; keep | The clause |
| S3-43 | Chapter 10's 668.3 is in no table of its worked example | add the Overdispersion Test table; cite the figure | The table |
| S3-57 | The Tobit family's contrast "unlike Linear Regression" | make it self-contained, and "inconsistent" for "biased"; state it directly | The first |
| S3-76 | A guard in `quickstart.R` for an `enable:` rule that is not a plain option | add; leave | Add |
| S4-06 | Chapters 9 and 10's tables carry one more digit than jamovi | say so once per chapter; round to jamovi | Say so |
| S4-17 | Figure 10.5 small in print | leave; a results-only crop | Leave |
| S5-04 | Markers that cover their labels | marker positions at the retake, or `markers.R`'s default offset | At the retake |
| S5-17 | PDF pages left largely blank | (1) breakable tables in `rm-body.typ` now; (2) narrow panel shots at a width by their crop; (3) accept | (1), and (2) as the owner's design choice |
| S5-19 | "the one place in this manual that names Stata" (it is also in every page's contents) | "the one appendix that names Stata"; keep | The first |

Three fixed findings carry a smaller question: S5-01 (keep "tick", the module's word, as recommended); S3-77 (whether Appendix B discloses the one rerun the owner accepted outside its class, recommended); S3-80 (a Publishing step that writes the DOI into each Release's notes, as an alternative to the new sentence).

### 24.6 For the 1.5.0 retake

Recorded in Section 15 (its D3g block): the twelve widened results shots, the shots that need new images or marker positions, and the on-screen checks.

### 24.7 The checks

- **The render** (render 3, 4:02 to 4:08 PM): web and PDF, veraPDF PDF/UA-1 PASSED, stderr empty; 580 pages, tagged; every check chunk passed, since the render stops on one that fails. Earlier renders: render 1 (after S1 and S2) passed; render 2 stopped twice, once on two lines the edit tool had joined in `R/quickstart.R` (fixed, and the tool corrected) and once on S3-41's double listing; render 2c passed.
- **The web book:** 31 pages; 0 requests to another host; 111 images, each with alt text; 0 broken internal links; figure numbers 1.1 to 23.4, 111, the same as the PDF's.
- **Coverage:** `options_map.R --check` exits 0 for all eleven analyses, and `coverage.csv` is unchanged.
- **Chapter 24's counts** are computed: 79 messages that stop the analysis, through `rm_msg_stops()`.
- **The Stata word scan:** 0 hits outside Appendix C, in the PDF's text and, case-insensitive, in every source under `manual/` (the chapters, the catalogs, `shots.yaml`, the helpers and the examples). The first scan found two, both from this phase's wording (S3-68, S3-77), and both were reworded.
- **The writing standard:** the 703 added lines were scanned for "significant", causal verbs, em dashes and British spellings; nothing remained after the two rewordings above.
- **Layout:** no page of Chapter 25 holds only a heading (7 before); Figure 2.2's marker list ends 9 pt above the page number (it shared the line before).
- **The review copy:** `jamovi_dev\d3g_work\review\raidermetrics_D3g.pdf`, SHA-256 `a8b81e3e…`.
- **The files:** `git diff --name-only b8f1407` lists only files under `manual/` and `MANUAL_SPEC.md`; there is no untracked file.

### 24.8 Choices a careful reader could have made differently

1. **The verification by nine read-only helpers,** one per group of the audit's helpers, with the main session reading every verdict and checking several itself, rather than verifying all 231 in the main session.
2. **Findings that rest on jamovi's live panel:** S3-06 left as it is and given to the owner, as the prompt says; S1-28 and S4-20 fixed, since jamovi 2.7.41's installed code and the screenshots settle them, and listed for the on-screen checks.
3. **Marker positions** (`anchor`, `dx`, `dy`) treated as outside the allowed fields of `shots.yaml`: label-only fixes where one exists (S4-02, S4-15, S4-21), the positions to the retake list, and S5-04 to the owner.
4. **The nine moved shots** placed just before the paragraph or table that reads them, with no new lead-in sentence.
5. **Seven new slots** in the shared catalog, rather than per-chapter overrides; and wording that holds in all three Tobit-family chapters where a slot was not needed (S3-07).
6. **Chapter 25's quick starts set at 9 pt** in the PDF (S5-14), rather than a block that keeps the heading with its callout.
7. **S3-41** resolved by removing a sentence only, since its proposed fix broke Section 16's one-listing rule.
8. **Three findings the verifiers marked holds or partly** given to the owner as choices between edits (S3-43, S4-17, S5-04).
9. **S5-08:** Pagan and Vella's citation, which the verifier gave from memory, checked against RePEc before use.

### 24.9 The owner's decisions applied (2026-12-07)

The owner's decisions (Section 10.11) were applied on the manual's side, in the same uncommitted change:

- **S2-01:** the model test's reading in Chapters 2, 4 to 8 and 14 now says that the data are hard to reconcile with slopes (or coefficients) that are all zero, or that the test asks whether the slopes are all zero or whether the predictors are jointly associated with the prediction; Section 12's example sentence reads the same way.
- **S1-35 and S2-29:** Chapter 18 and the `sw_range` explanation say that the footnote's 4 to 2,000 rows is a cautious range, the algorithm's own being up to 5,000.
- **S1-43:** Chapter 14's Breusch–Pagan bullet describes the sign case (option A); the module's Notice comes in 1.5.0 with its tests, and that commit replaces the sentence with the Notice's description (Section 8's rule).
- **S1-57, S2-21, S2-39, S2-42, S3-03, S3-15, S3-17, S3-43, S3-57, S4-06, S5-19, S3-77:** as recommended in Section 24.5 (the explanations of `me_limits_none` and `no_rows`'s shown wording; Chapters 4, 10, 12, 14 and 16; the Poisson and Negative Binomial quick starts' calls without the exposure; the Overdispersion Test table in Chapter 10's zero-inflated example; the Tobit family's contrasts made self-contained, with "inconsistent"; one sentence before each count chapter's tables; Appendices B and C).
- **S3-76:** `R/quickstart.R` stops on an `enable:` rule that is not a single option. **S5-17:** `styles/rm-body.typ` lets a results table break across pages. S2-35, S3-06, S4-17 and S5-04 need no change now (S3-06 and S5-04 are on Section 15's list).
- **S3-09:** the four passages of Chapter 23 rewritten as the owner set out: the parts of a formula read from one indicator on the household panel; the transform example `$source / 100`, a percentage made a share; the recoding paragraph with Interval Regression's six contribution-rate bands, listed from the top down; the row and column functions introduced with household income, the column functions first.
- **The filter conflict, settled from jamovi 2.7.41's installed files** (`Resources\server\jamovi\server\compute\checker.pyc`, disassembled read-only with jamovi's own Python; `jamovi_dev\d3g_work\filter_evidence.txt`). The message "Filters may not reference columns using 'V' or column functions" is raised in one place only, the checker's `visit_Name`, when the formula being checked is a filter and the column it names is not a filter and uses a column formula. `visit_Call`, which checks every function a formula calls, has no rule for filters, and neither the column module (`column.pyc`) nor the filter rewriter (`transfilterifier.pyc`, which makes a later filter see only the rows that pass the earlier ones) refuses anything. So in 2.7.41 a column function written in a filter is accepted, and a filter naming a computed variable that uses one is refused, as Chapter 23 says; the documentation page's sentence does not match 2.7.41's code. The text is unchanged, and the check is on Section 15's list for the 1.5.0 retake.
- **The render after the decisions** (render 4, ending 4:58 PM): web and PDF, veraPDF PDF/UA-1 PASSED, stderr empty; 577 pages; 0 requests to another host, 111 images with alt text, 0 broken internal links, figure numbers 1.1 to 23.4 equal in both formats; `options_map.R --check` exits 0 for all eleven and `coverage.csv` is unchanged; every check chunk passes; the Stata word scan finds nothing outside Appendix C; no page of Chapter 25 holds only a heading. The review copy is replaced (SHA-256 `acb50e07…`).

## 25. D5a result (2026-12-07)

D5a made the module fixes the owner decided for 1.5.0 (Sections 10.5, 10.7, 10.11 and 24.4), each with its tests and the manual's text in the same commit (Section 8's rule). It ran from 5:46 PM to 8:15 PM by the clock (the report at 8:15 PM), on `dev-1.5` from `f3c8c0f`. jamovi and Stata were not used, and the installed module stayed `main`'s 1.4.1 build. The specification is `MODULE_1_5_0_SPEC.md`: every change, the old and new text of each message (its Section 2, W1 to W38), the zero-SE guard's investigation (Section 3), and NEWS items drafted for D6 (Section 5).

### 25.1 The commits

| Commit | Group | What |
|---|---|---|
| `ce84d9a` | 1, the usage line | Binary Regression's usage line gains `eventLevel = NULL`; the new `test-usage-lines.R` runs all 23 usage lines of the eleven analyses on their bundled data and never skips; it found a second defect, Interval Regression's bracket example naming a column no bundled data set holds, rewritten to build it (W37, W38). The catalog generator made idempotent, and S1-03. `MODULE_1_5_0_SPEC.md` |
| `cdad824` | 2, wording | W1 to W24 (Section 24.4's wording rows and four wording points), every expected copy in the tests, the item files and the README's quotes, and dated notes in nine specifications |
| `a6be9f6` | 3, behavior | S1-02, S1-04, S1-07, S1-32, S1-41, S1-42, S4-20 and S1-09; three new codes |
| `8cae921` | 4, margins and guard | Panel Regression's predictive margins for an omitted factor (Section 10.7), and the zero-SE guard |
| `78fb438` | 5, Breusch–Pagan | The Notice `bp_wrong_sign` (S1-43), and a fix to group 4's footnote, which Part 3's comparison found on Ordered Regression's thresholds |

### 25.2 Invariance

- **The estimators (74c):** a copy of `validation/74c_compare_results.R`, outside the repository, with `f3c8c0f` as its base instead of `release-1.0.0`, run on the final code: 115 cases, 112 fitted in both trees and 3 rejected in both, every one of 1,531 elements `identical()`, none needing the R3 class. No case of its grid reaches a changed estimator path.
- **The layer:** every table, footnote, cell footnote and Notice of 41 analysis runs (every analysis, its SE types, the effects tables, the new behaviors' cases), in `f3c8c0f` and in the final code: 12,303 cells compared, 302 differences, each in an expected class: 203 notes added and 38 changed (the S1-02 footnotes and the W changes); 34 cell footnotes (32 exact-zero differences, W30, and 2 omitted margins); 16 cells (the omitted margins, the constraints table, the R² of exactly 0); 4 Notices added and 3 changed; 2 cases that stopped and now run or stop with their own message (S1-04, S4-20); 1 table made visible (S1-07). The first comparison also found 20 zero-SE footnotes on Ordered Regression's thresholds, a defect of group 4, fixed in group 5.
- **The guard's constraint** (Section 10.7): the targeted run of group 4 (77 files: every headless, terms, margins, parity, reference, cross-check, edge-matrix, panel and invariance file) and the full suite pass with no existing expectation changed.

### 25.3 The full suite

Once, on `78fb438`: 1,837 tests, 116,522 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips, 7:41 to 8:10 PM with 16 workers. Against the 1.4.1 gate (1,822 and 116,300), the 15 tests and 222 expectations of the two new files.

### 25.4 The manual's checks (render 5)

Web and PDF rendered, veraPDF PDF/UA-1 passed, stderr empty, 584 pages; no request to another host; 111 figures, each with alt text, numbered the same in both formats; no broken internal link; coverage passes for all eleven analyses; every check chunk passes; 202 explanations, none empty; the Stata word scan finds nothing outside Appendix C, in the PDF and in the sources. Chapter 24's check chunk counted 198 codes; it now counts 202.

### 25.5 For the 1.5.0 retake

Recorded in Section 15 (its D5a block): the shots whose images show a changed text, and `ols-panel`'s marker selector, which must follow the new weights label.

### 25.6 The owner's approval (2026-12-07)

The owner approved D5a's report: the wording table (W1 to W38) and the twenty choices, with one change, W13, which now reads "The normal approximation behind the Shapiro–Wilk p-value is most reliable for 4 to 2,000 observations and is stated for up to 5,000; this model has {n}." It was applied as `5e1005e` ("D5a 6"): `R/diag_layer.R`, its expectation in `test-diag-headless-1.R`, the `sw_range` explanation and the catalog (standing rule 3; Chapter 18's sentence still holds). Its targeted tests with `test-ascii.R`: 14 tests, 580 expectations, 0 failed, 0 warnings; the render passed veraPDF PDF/UA-1. The records were then committed and `dev-1.5` pushed.

## 26. D5b result (2026-12-07)

D5b did the rest of Section 8's D5 row: `00refs.yaml` (MD-8), the README's rewrite with `R_EQUIVALENTS.md` and the moved tests (Section 6, MD-14, MD-20), `test-manual-examples.R` (Section 5, item 3), `CITATION.cff` (MD-15) and the build checks (Section 5, item 5). It ran from 9:50 PM to 11:30 PM, the report by the clock, on `dev-1.5` from `a6c00df`. jamovi and Stata were not used, and the installed module stayed `main`'s 1.4.1 build. The version, the analyses' versions, NEWS.md, `DESCRIPTION` and `jamovi/0000.yaml` are D6's.

### 26.1 The commits

| Commit | Group | What |
|---|---|---|
| `a42435a` | 1, `00refs.yaml` | `jamovi/00refs.yaml` (one entry, `rmmanual`, "raidermetrics user manual (edition 1.5.0)", at the manual's site); `refs: rmmanual` at the top of the eleven `*.r.yaml`; `R/00jmv.R` and the eleven `R/*.h.R` regenerated (only each results class's `refs="rmmanual"`) |
| `8622fdf` | 2, the README | README.md as NEW TEXT 1 (500,850 bytes to 2,870); `R_EQUIVALENTS.md`; the eleven readers retargeted; REVIEWERS.md; Chapter 22 and `examples/syntax.R` |
| `b53d501` | 3, the examples | `tests/testthat/test-manual-examples.R`; the examples' header comments |
| `d33c644` | 4, the citation | `CITATION.cff`; `manual/R/cite.R` reads it |
| `8ed4a1c` | 5, the build checks | `manual/tools/check_build.mjs`; three accessibility fixes in `manual/`; `manual/README.md`; `.Rbuildignore` |

### 26.2 `00refs.yaml` and its UI items

- **The round trip and saved files:** `test-syntax-roundtrip.R` (D1 left it unrun) and the legacy files' tests (`test-legacy-1-1.R` to `1-3`), with `test-init-zero-rows.R`, `test-library-metadata.R`, `test-usage-lines.R`, `test-module-1-5-0.R` and `test-ascii.R`: 33 tests, 5,000 expectations, 0 failed, 0 skipped, 0 warnings. No `.a.yaml` changed, and the generated options classes are byte for byte the same: a saved file's options are unchanged (D1's probe opened files saved with the references in 1.4.1, Section 13.8).
- **The UI items are not in the item files.** No check of `uitest/run.mjs` reads the References section: every check reads one analysis's results frame, and jamovi draws the section in the main window (`jmv-references`, Section 13.8). The items need a new check kind, a change to the runner that D5b could not make (only the item files were open to it) and that CLAUDE.md ("UI suite") requires to be run on one item file in jamovi before a gate. The draft (a `references` check in `run.mjs` and `lib/jamovi.mjs`, and the eleven items, `D5`, one per file) is in the D5b report, for the owner.
- **Line endings:** a fresh clone with `core.autocrlf=true` checks out `R/00jmv.R` with CRLF, and `prepare()` (so every build) rewrites it with LF, so `git status` lists it as modified (seen in a scratch clone). `.gitattributes` pins `R/*.h.R`, not `R/00jmv.R`; the line `R/00jmv.R text eol=lf` is for the owner, before the gate.

### 26.3 The README, `R_EQUIVALENTS.md` and the moved tests

- **README.md** is NEW TEXT 1 with the manual's link, the Releases page, MD-20's opening, the validation repository's link at `release-1.5.0` (D-6 (a)), and the independence statement and the trademark notice, each checked character for character against `.github/README.md` and CLAUDE.md. Its links are the table's: Releases, the manual, NEWS.md, the validation repository at the tag, LICENSE, the issue tracker and jamovi.
- **`R_EQUIVALENTS.md`** holds, word for word, "How it was developed" (as its preface, for the owner's choice), "Running an analysis in R" (with its `outputs-r` block), "Using the syntax in R" (with the eleven R-equivalent blocks), "Relation to R defaults" and "For developers"; only NEW TEXT 5's private-repository sentences were removed. Its 56 marker blocks are identical to the README's, and every other moved line is the README's but those deletions (a section-by-section comparison). A new preface (the owner's wording to approve) says what the file is and that a section it names and does not hold is the README of `release-1.4.1`'s.
- **Why two more sections than MD-14 names:** "Running an analysis in R" carries the `outputs-r` block and "Using the syntax in R"'s prose the context the blocks refer to ("as above"); "Relation to R defaults" keeps the numbers and the R behaviors that Chapter 22's five tables leave out (Section 4.3), and script 27 reads its two tables (below).
- **The readers** (rule 4 from 1.1.0; the search: every file reading `README.md` in `tests/`, `validation/`, `uitest/` and `manual/`): `helper-readme-terms.R` and the ten `test-*-r-equivalent.R` files, retargeted; `test-outputs.R`, through the helper. With `test-ascii.R` and `test-crosscheck-marginaleffects.R` (which only names the README in comments): 63 tests and 15,999 expectations before and after, file by file, 0 warnings.
- **A reader outside `tests/`:** `validation/27_r_readme_defaults.R` reads the README's "Relation to R defaults" tables, and now stops ("README section not found"). Nothing in `validation/` was changed (Section 7). A scratch copy with its two strings changed (`R_EQUIVALENTS.md`; the end marker `## For developers`) gives `27_r_readme_defaults.csv` byte for byte (SHA-256 `48e18887…`, 43 of 43 entries found). For the owner.
- **The coverage of what left the README:** five read-only audits compared every README section that left with the manual. The facts the manual lacks are listed in the D5b report, for the owner; none was added to the manual. The README of `release-1.4.1` keeps them in the validation repository.
- **REVIEWERS.md**'s nine references to the README's sections now point to the manual, `R_EQUIVALENTS.md` or the README of `release-1.4.1`. Chapter 22 and `examples/syntax.R` no longer call the CSV example "the README's".

### 26.4 `test-manual-examples.R`

It sources every `manual/examples/*.R`, runs each example function on the data its chapter passes it (an example function without a map entry fails), and records the 58 analysis calls (binreg 16, ols 15, panelreg 5, nbreg 4, fracreg, intreg, ordreg and poissonreg 3 each, mnreg, tobitreg and truncatedreg 2 each). Each call's code, as syntax mode writes it, runs through the round trip's helpers in a library of raidermetrics and its dependencies only, on data read from CSV files written with 17 significant digits; every table equals the module's own within 1e-12. Chapter 22's CSV example and estimator call, Chapter 20's saved values and Chapter 15's log of `x1` run in the same session and give what they give in-process. Chapter 23's formula recipes and Chapter 22's `factor_code` and `formula_code` call no raidermetrics function and are not run. Alone with `test-ascii.R`: 4 tests, 318 expectations (311 its own), 0 warnings, 1.4 min. It never skips.

### 26.5 `CITATION.cff`

CFF 1.2.0, valid against the format's schema (draft-07, `jsonschema`; a deliberately invalid license was refused): the title, Donald Lacombe of Texas Tech University (no ORCID), version 1.5.0, `GPL-2.0-or-later`, the package repository, the manual's site, and the message that each release's DOI is on the Releases page and its Zenodo record; no DOI and no `date-released`. `manual/R/cite.R` reads it (`source` "CITATION.cff"): until release step 1 the date is `jamovi/0000.yaml`'s, and a version ahead of DESCRIPTION's gives way to it, so that Appendix A's check (the citation's version equals the edition) holds; one behind stops the render. Appendix A prints "DOI not yet assigned".

### 26.6 The build checks

`manual/tools/check_build.mjs`, run after `render.ps1`; each check fails loudly, and the run ends "BUILD CHECKS PASSED" only when every check passes: alt text; internal links; external links (requested; the addresses that wait for publishing listed and reported); veraPDF PDF/UA-1; axe (axe-core as Quarto bundles it, with `axe-check.js`'s options, in headless Chrome) and no request to another host; the messages' explanations; the one-appendix word scan (web text, PDF text and sources, the navigation's entry aside); the citation's version.

- **What it found, fixed in `manual/`:** Quarto's gray `#6d7a86` (4.39:1) in figure captions, block quotations and the contents list's section numbers, now `#66717d` (4.97:1; axe `color-contrast`, on every page); two blank header cells in Chapter 10 (`empty-table-header`), now holding the visually hidden text "Term"; a second table of the same caption on a page labeled "`<caption> (2)`" (`landmark-unique`, Chapters 10, 15 and 16). Its own first run also had three harness faults, fixed before the commit (links read after Quarto's script had rewritten them; veraPDF's command line; a multi-line `Rscript -e`).
- **The final run** (render 3, 5.5 min; the checks 0.7 min): web and PDF, veraPDF PASSED, stderr empty; 111 images with alt text on 31 pages, and 110 shots with alt text; 3,046 internal links, none broken; 13 external addresses, 11 answering 200 and 2 waiting for publishing (`https://github.com/DJLacombeTTU/raidermetrics/releases` and `https://github.com/DJLacombeTTU/raidermetrics-validation/tree/release-1.4.1`, both 404 while private); 0 axe violations; no request to another host; 202 codes, 202 explanations; no hit outside Appendix C (PDF pages 577 to 582 of 584); `CITATION.cff` 1.5.0 against DESCRIPTION's 1.4.1, expected until release step 1.
- **A negative control** on a scratch copy of the book (a missing alt, a broken fragment, a broken file link, a planted name) failed each of those checks.
- **Tools outside the repository:** Chrome, the UI suite's `playwright-core` (`npm ci` in `uitest/`), and Git for Windows' `pdftotext` (xpdf 4.06), each overridable by an environment variable.

### 26.7 What ships, and what does not

- **`.Rbuildignore`** gains `R_EQUIVALENTS.md`, `CITATION.cff`, `test-manual-examples.R`, the ten `test-*-r-equivalent.R` files and the two README helpers; `manual/` and `MODULE_1_5_0_SPEC.md` were already there. `test-outputs.R` stays: one of its ten tests reads `R_EQUIVALENTS.md`.
- **The `.jmo`** (hard rule 7, checked without a jamovi build): the compiler copies every top-level file and folder not starting with `.` (so `manual/`, `R_EQUIVALENTS.md` and `CITATION.cff` reach its staging), and `R CMD INSTALL` installs only the package's parts. Installed into a scratch library with R 4.5.3: DESCRIPTION, LICENSE, Meta, NAMESPACE, NEWS.md, R, data, help, html, i18n; none of the three. Under R 4.6 (28.14) README.md ships too, now 2,870 bytes.

### 26.8 The full suite

Once, on `8ed4a1c`, pinned to the performance cores at High priority with 16 workers (each read back High, 65535), from 10:51 PM to 11:23 PM: **1,838 tests, 116,833 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes.". Against D5a's 1,837 tests and 116,522 expectations: the 1 test and 311 expectations of `test-manual-examples.R`. The moved tests and every other file kept their counts.

### 26.9 For D6 and D8

- **The package tree (Publishing, CLAUDE.md "Releasing a version", step 4)** gains `CITATION.cff`, so that GitHub shows "Cite this repository" and Zenodo reads it (Section 3.5): the `git ls-tree` list becomes `DESCRIPTION NAMESPACE LICENSE NEWS.md README.md CITATION.cff R jamovi data .Rbuildignore .gitignore .gitattributes`, a CLAUDE.md change for the owner. `R_EQUIVALENTS.md`, `manual/` and the tests stay in the validation repository only, which takes the tag's whole tree.
- **The addresses to recheck after going public** (404 or private until then): the Releases page; the issue tracker; the package repository itself; the validation repository at `release-1.5.0` (README, Appendix B) and at `release-1.4.1` (`R_EQUIVALENTS.md`, REVIEWERS.md); the manual's site (README, Appendix A, `00refs.yaml`, `CITATION.cff`). The build check lists those it finds as links.
- **D6:** `CITATION.cff` gains `date-released` with DESCRIPTION's version and 0000.yaml's date; then `cite.R`'s fallback is unused and the build check's citation line reads equal.
  *Note (release step 3, 2026-12-12):* D6 left `date-released` for release step 3 (Section 30.1), which set it to the tag's date, `"2026-12-12"` (the owner's G5), not 0000.yaml's 2026-12-08. `cite.R` now reads it, and its fallback is unused; Appendix D reads it too, by the owner's change in the same step (Section 33).
- **Stale outside D5b's files:** `.github/README.md` sends the do-files' user-written commands to "the package README, 'For developers'", now in `R_EQUIVALENTS.md`; CONVENTIONS.md Section 6 places the Stata equivalence and "Relation to R defaults" tables in the "README and spec". Both are for the owner.

### 26.10 The owner's decisions applied (2026-12-08)

The owner settled the D5b report's nine decisions on 2026-12-08, accepted its eighteen choices, and authorized the `.github/`, script 27, CONVENTIONS.md and CLAUDE.md changes named below. Each went in as a new commit on `dev-1.5`:

| Commit | Decision | What |
|---|---|---|
| `ef5c3a7` | 1, 3, 9 | "How it was developed" on `.github/README.md` in the adapted text, and out of `R_EQUIVALENTS.md` (its section, its contents entry, and the link in "For developers", which now names the front page); the README's requirement line, `upgrade = "never"` sentence (the 1.4.1 README's, word for word), copyright line and e-mail contact; `.github/README.md`'s "For developers" pointer to `R_EQUIVALENTS.md`; CONVENTIONS.md Section 6 (where the Stata and R tables and the R-equivalent blocks are from 1.5.0); CLAUDE.md's package-tree list with `CITATION.cff` |
| `3a03be4` | 2 | the ORCID `https://orcid.org/0000-0003-0668-4047` under the author in `CITATION.cff` |
| `e9a542c` | 5 | script 27 reads `R_EQUIVALENTS.md`, its end marker `## For developers`, with its header comment |
| `f088659` | 7 | `.gitattributes`: `R/00jmv.R text eol=lf` |

Decision 3's other points ((a), (b), (c), (e) to (h)) and decision 8 (`cite.R`'s transitional rule) approved the text as built; decisions 4 and 6 are records (Sections 7 and 26.11).

- **`CITATION.cff`:** valid CFF 1.2.0 against the format's schema; a truncated ORCID was refused, and the ORCID's check digit (ISO 7064 MOD 11-2) is right. The schema's ORCID pattern has no end anchor, so it accepted a trailing extra character. Appendix A renders as before: `cite.R` reads the authors' names, the title, the version and the URLs, not the ORCID, so the printed citations are unchanged.
- **Script 27,** rerun pinned into a scratch folder: 43 of 43 entries found, stderr empty, `27_r_readme_defaults.csv` byte-identical to the committed file (`48e18887…`), 12.4 s.
- **The targeted tests** (the eleven readers of `R_EQUIVALENTS.md`, `test-outputs.R`, `test-crosscheck-marginaleffects.R` and `test-ascii.R`), on the edited tree: 13 files, 63 tests, 15,999 expectations, 0 failed, 0 skipped, 0 warnings, file by file as before, 6.4 min.
- **Render 4** (4.9 min): web and PDF, veraPDF PDF/UA-1 PASSED, stderr empty. **The build checks** (0.7 min) all pass with render 3's figures: 111 images with alt text, 3,046 internal links, 13 external addresses (11 below 400, the same 2 waiting for publishing), 0 axe violations, 202 codes with explanations, no hit outside Appendix C, and the citation's version as expected.
- **Line endings:** a scratch clone of `f088659` with `core.autocrlf=true` checks `R/00jmv.R` out with LF, byte-identical to `prepare()`'s output, and `git status --porcelain` is empty.
- **Not changed, stale:** CONVENTIONS.md Section 3 still places the departures from Stata's and R's defaults "in the README under known behaviors" (the README of `release-1.4.1`; the manual has them only in part, Section 26.11). It was outside decision 9's Section 6.

### 26.11 For a later manual phase: the README facts the manual lacks

The owner's decision 4 (2026-12-08): a later manual phase adds
- **the user-facing limitations** as a short paragraph in each analysis chapter;
- **"Out of scope"** in Chapter 3;
- **one sentence per Monte Carlo study** in Appendix B, its numbers read from the study's files;
- possibly **an appendix on how the bundled data sets were simulated**.

The validation figures stay in the validation repository. The list below is D5b's five read-only audits of the README sections that left it, as the D5b report gave it (line numbers are the README's at `a6c00df`, which match `release-1.4.1`'s line for line: D5a reworded five lines in place; the README of `release-1.4.1` keeps every fact):

#### A1: README lines 36-169 (What it does now, terms, diagnostics, saving, plotted values)
- l.124: Breusch-Pagan's nR^2 form is Koenker's (studentized) version; the manual says "nR^2 form" without naming Koenker.
- l.128: the skewness and kurtosis test uses Royston's adjustment; the manual names Royston only for Shapiro-Wilk.
- l.116: Papke and Wooldridge's RESET-type tests for Fractional Regression are out of scope; the manual never says so.
- l.115: the reason Truncated Regression has no heteroskedasticity or normality test (nothing to validate against; truncreg has no het()) is absent; the fact itself is in Chapter 12.
- l.114: the reason Ordered Regression has no heteroskedasticity or normality test of the latent errors (it would need a model the module does not add) is absent.
- l.112: the IIA tests that perform poorly (Hausman-McFadden, Small-Hsiao) are not named; the manual says "the usual tests" with Cheng and Long (2007).
- l.130: tobcm gives the statistic only after `version 12: tobit ..., ll(0)`; Appendix C says only "for a lower limit at zero".
- l.103: the timing example (about 20 s to redraw the multinomial probit's margins plot) is absent; the manual says "longer".
- Discrepancy (manual more precise): l.85 says centering changes no "test of a term"; the manual (15 l.133, 18 l.123) says the main effect's row in Tests of Model Terms changes.

#### A3: README lines 498-767 (outcomes with zeros, Installation, Running an analysis in R, Using the syntax in R prose)
Outcomes with zeros or negative values: fully covered (Chapter 15).
Kept in R_EQUIVALENTS.md (moved verbatim with "Running an analysis in R" and "Using the syntax in R"), not in the manual:
- 537: the installation also brings rlang, jsonlite and base64enc.
- 586-594: the syntax round trip's 72 settings, in a fresh library with only raidermetrics, jmvcore, R6 and dependencies, on read.csv() data (the manual's Appendix B gives the method, not the list).
- 609: without upgrade = "never", install_github updates jmvcore and the other dependencies (asking first when interactive); jamovi is unaffected.
- 611-616: the bundled data sets are installed with the package; jmvReadWrite::read_omv(system.file(...)) reads them with jamovi's level order.
- 634-647: no example call with `vary =`.
- 662: syntax mode always writes seType for the count analyses and the limits for Tobit and truncated regression, and why.
- 708-711: decomposeFormula's other shorthand losses: ~ x1*x2*x3; ~ x1*f1 + x2; ~ (x1 + x2 + x3)^2 read as three names; ~ x1 + x1:x1 read as a square.
- 715: syntax mode writes only the 1.2.0 options that are set.
- 730: the Tobit family's bootstrap restores R's random-number state.
- 732/764: inflModelTerms as the R argument, and none written for a main-effects inflation equation.
Lost from the package README (Installation stays only in NEW TEXT 1's short form, not moved to R_EQUIVALENTS.md):
- 521: a .jmo works only on the operating system it was built for (the manual says only "the series"; NEW TEXT 1's side-load bullet does say both).
- 531: building from source with R 4.5, Rtools and jmvtools::install(), with jamovi open or closed.

#### A5: README lines 5225-end (How it was validated, Known behaviors and limitations, Out of scope)
How it was validated:
- the largest relative difference of each comparison (about 1e-13 to 4.3e-7); 1.4.0's panel per-row values (pipeline 100) checked against Stata only; Fractional's references used `ml` where `fracreg` stops short; the R references polished to the maximum or checked against VGAM, censReg, truncreg and plm.
- the Tobit-family bootstrap: 9,999 replicates in 4 cases; the module's p-value equals the R reference's exactly from the same draws.
- the specific invariance results: identical design matrices; 918 elements within 6.4e-14 (1.1.0); 1.3.0's four and 1.4.0's three exceptions; 21 scripts byte-identical (the manual points to NEWS).
- the findings of every Monte Carlo study but the linear one (fractional model-based Wald size 0.2%/0.0%; Poisson model-based coverage 43-62%; NB's maximum at alpha = 0 in 57.2% of replications, LR size 2.8%; ZI LR sizes; Tobit, interval and panel coverage; study 86's lowest coverage 90.2%; study 94; study 99; the score-test guard's 7.75% on clustered data).
Known behaviors and limitations:
- 5422: CSV import sorts text levels alphabetically; .dta levels follow the data order, not the value labels.
- 5423: jamovi may list an integer column's levels highest to lowest when it is set to Nominal.
- 5427: the overflow warning also applies to relative-risk and incidence-rate ratios (about 710 and above; about -745 or below gives 0).
- 5424, 5435, 5437, 5438, 5445, 5446, 5460, 5479-5486, 5490, 5502, 5514, 5517, 5527, 5531: the specific Stata and R behaviors contrasted (Appendix C states them only generally).
- 5444, 5454, 5473: one-extreme, two-outcome or no-interior separation has finite estimates and is fitted.
- 5447: SPost13's brant is wrong when a term is omitted.
- 5448: the clustered rejection rates of the proportional-odds tests (Brant 0.162; LR 0.214 and 0.178; Wald 0.168 and 0.130).
- 5455: mprobit's probitparam scales the SEs by 2^-1/4, not 2^-1/2. 5456: mprobit accepts weights with model-based SEs 44% too small.
- 5458, 5498: run times (multinomial probit about 5-9 s; zero-inflated about 1-5 s, about 30 s with a square in the inflation equation).
- 5466: fracreg's pseudo R^2 cannot reach 1 (0.379 at most in the example). 5467-5471: fracreg's silent failures. 5472: fracreg checks the range in single precision.
- 5491: zinb can report convergence below a higher point; the module searches such directions after every fit.
- 5506, 5518: with variable limits, Stata's `margins, atmeans` uses the first row's limits.
- 5508 (stale in the README): no LR test of Tobit against Cragg's two-part model, with its Monte Carlo result.
- 5510: the heavy-truncation Monte Carlo figures (1.6% without a maximum; median 0.24, SD 0.92).
Out of scope (5538): the manual states only two-way interactions, no IIA tests, no back-transformed log predictions and no frequency weights. Absent: survey strata and PSUs; analytic weights; cloglog and cauchit links; instrumental variables; nonlinear and dynamic panels; bootstrap SEs; penalized estimation; multiway clustering; truncation in Interval Regression; Heckman; Tobit with heteroskedastic or non-normal errors; NB1; an offset in the inflation equation; hurdle models; multinomial probit with correlated errors; conditional, mixed and nested logit; the heteroskedastic fractional probit; two-part and beta models; Papke-Wooldridge tests.

#### A4: README lines 4761-5224 (Stata equivalence, Relation to R defaults, Conventions)
Relation to R defaults: kept verbatim in R_EQUIVALENTS.md (its numbers and the R behaviors Chapter 22's five tables leave out: about 60 rows, A4's report).
Stata equivalence, absent from Appendix C:
- 4765/4773-4774: the weighted HC1 and CR1 sandwich formulas (w_i^2 u_i^2; s_g = sum w_i u_i x_i).
- 4805: the thresholds equal Stata's `cut`_j and minus gologit2's `_cons`_j.
- 4814: the constraints test as `lrtest po gen, force` (force required) and `test [#1]x2 = [#2]x2 = ...`.
- 4815: gologit2's `autofit` fails on factor products.
- 4830-4831: SPost13's `mlogtest, wald lr` (continuous predictors only), `mlogtest, combine lrcomb`, and `lrtest` against a `constraints()` fit.
- 4874: `inflate()` is required; `inflate(_cons)` for the intercept alone; `probit` sets the link.
- 4884/4951: `margins, dydx()` on a generated log/IHS variable is per unit of the generated variable; the module's is per unit of x.
- 4898: tobit reports sigma^2 (`/var(e.y)`), truncreg `/sigma`.
- 4901: the Tobit-family statistics as `margins ... predict(xb)`, `ystar(a,b)`, `e(a,b)`, `pr(a,b)`.
- 4904: truncreg can stop with r(430) where a maximum exists; tobit reaches the maximum.
- 4981: White's test drops the same columns, with the same df, as `estat imtest, white`.
- 4991: `linktest` refuses after `fracreg` and `intreg`.
- 4992: `xtserial` refuses factor variables and weights; time dummies go in as variables.
Conventions (R column only, all also in "Relation to R defaults", kept): sd() takes no weights; R's f:x gives every level a slope; most R fits report separation as converged; lm() stops on +-Inf.

#### A2: README lines 170-497 (the eleven analyses, example datasets)
- 184: under Log, an IHS covariate's percentage effect is 100 x AME; a factor level's with interactions is the average of the rows' exact changes.
- 259: CSV text levels are imported alphabetically (stated for Interval Regression only, not for Multinomial's default base).
- 274: the citation Papke and Wooldridge (1996) for the fractional model.
- 283: the sentence "If 'y' is a percentage, divide it by 100." and its trigger.
- 308: at alpha = 0 the overdispersion statistic is 0 with p = 1.
- 311: the exposure or offset never enters a term, and the exposure variable cannot also be a covariate.
- 328: why Vuong's test is not offered (nested on the boundary; Wilson 2015, Economics Letters 127) and its Monte Carlo rejection rates.
- 330: the existence check after every zero-inflated fit (restarts along each inflation coefficient, LP directions); 6 of 500 ZINB samples had no maximum.
- 337: the Transformations list gains rows for inflation-only covariates; focal and moderator from either equation.
- 339: an inflation square's time (26-29 s on 2,000 rows; 2-3 s on 500), and the advice to set other options first.
- 340: a ZINB with an inflation square usually has no maximum on the bundled data.
- 346-349: the score test example's caveats (High income not flagged; p = 0.042 borderline; independent rows assumed, 7.75% vs 5.45% on clustered data; no clustered form).
- 378: Tobit separation found by LP, with concavity in Olsen's parameters.
- 379: Truncated Regression's existence condition (concavity in natural parameters; the CV < 1 rule; del Castillo 1994; 12,000 samples).
- 383: the heavy-truncation Monte Carlo (median 0.24 for a slope of 0.5 at 5% kept).
- 387, 473: the exact Notice wordings for Tobit-family margins with no statistic ticked and for first differences' predictive margins (in Chapter 24's catalog by code, not quoted in the chapters).
- 391: changing the replicates or the seed reruns only the normality test.
- 409: limits that vary by row are not offered for the marginal effects.
- 416: intreg's r(459) case; 18,000 simulated fits agreed.
- 418-426: the midpoint-OLS comparison (slopes about 40% smaller; 38% open bands; interval close to Tobit on exact values; current-status design).
- 438: jamovi's jReshape module converts wide data.
- 444-452: the panel coverage simulation and its table.
- 454: Baltagi and Chang's form of Swamy-Arora for unbalanced panels.
- 456: the Mundlak simulation's 33% coverage for a correlated time-invariant covariate.
- 461: the Hausman variance difference scaled by the FE variance's diagonal before the generalized inverse; 9.4% negative unscaled, 8% vs 5.8%.
- 466: Stata's xtreg, fe [pw] prints those statistics computed without the weights; the module's message counts the units.
- 478: under FE and FD a variable that does not vary within units is drawn blank as the focal or axis variable.
- 489-495: the data-generating processes (ordered logit with proportional odds; multinomial logit; fractional logit; Poisson-gamma with a cluster effect, months 6 to 36, excess zeros depending on x2 and income); `mode_code`; `hh_weight` constant within households.

## 27. D5d result (2026-12-08)

D5d wrote the raidermetrics Quick Start Guide (MD-23, Section 10.12) on `dev-1.5` from `5047e34`, from 9:44 AM to the report by the clock. jamovi and Stata were not used. Every change is in `manual/` and this file; nothing in `R/`, `jamovi/`, `tests/`, `uitest/`, `validation/`, README.md, NEWS.md, CONVENTIONS.md, CLAUDE.md, `.github/`, `DESCRIPTION` or a plan file changed. Not committed: the owner reviews first.

### 27.1 Preflight

jamovi was not running, and no other process held this clone. `dev-1.5`, `origin/dev-1.5` and `git ls-remote` all gave `5047e34d931ae824273dc14a706a5fc5c1592eaa`; the tree was clean. Render 0 (web and PDF, 5 min, veraPDF UA-1 PASSED, stderr empty) and the build checks passed as at D5b (111 images, 3,046 links, 0 axe violations, 202 codes, no hit outside Appendix C). Its web book and PDF text were kept outside the repository for the invariance comparisons (Section 27.6).

### 27.2 The build

- **Two documents, one project.** Quarto joins a list in a profile's file to the base file's list (a probe in a scratch project), so a `quick` profile beside `_quarto.yml`'s chapter list would have rendered both documents together. The manual's book (title, subtitle, chapters, appendices) moved to `_quarto-manual.yml`, the default profile (`profile: default: manual`); `_quarto.yml` keeps what both share. Its readers changed with it: `R/quickstart.R` (the chapters' numbers), `render.ps1` (the PDF's single document) and `check_build.mjs` (the word scan's one exception).
- **The guide's profiles:** `_quarto-quick.yml` (web, into `_book/quick`, so the site serves it at `/quick/`) and `_quarto-quickpdf.yml` (the single Typst document `_quick-pdf.qmd`, the manual's PDF route). A book's home page must be a root file whose name starts with `index.` (Quarto 1.11.9's `isBookIndexPage`), and `index.qmd` is the manual's, so the guide's is `index.quick.qmd`; Quarto writes it as `index.quick.html` and adds `quick/index.html`, a redirect to it.
- **Which document:** `rm_doc()` (`R/guide.R`) reads Quarto's `QUARTO_PROFILE`, which R chunks see (a probe).
- **Links to the manual.** Every guide chapter's setup writes `_guide_links.json` (git-ignored): the guide's own section ids, and every section of the manual's rendered web book with its address and its number as the manual shows it. `filters/manual-links.lua`, in the guide's profiles only, turns a reference to a manual section into a link, "Section 4.3.4 of the manual", before Quarto resolves references. The manual's web book is therefore rendered first; `render.ps1` does so, and stops a guide render that finds none.
- **`render.ps1`** gains `-Doc manual|quick|all` and renders, for `all`, the manual's web book, the guide's, the manual's PDF and the guide's PDF (`_book/raidermetrics_quick_start_guide.pdf`). A defect found in the first full render, a PowerShell variable `$out` that was the parameter `$Out` (PowerShell names ignore case), was fixed before any PDF of the guide was made.
- **`rm_shot()`** gains `max_height`, used only by the guide: in the PDF a shot taller than that at the text width is drawn narrower. The manual passes none, and its output did not change.
- **`rm_quickref_which()`** gives, in the guide, a column for the guide's page and one for the manual's chapter.

### 27.3 The guide as built

59 PDF pages, veraPDF PDF/UA-1 PASSED; 20 web pages.

| Section | PDF pages | Target |
|---|---|---|
| Title page and contents | 1-2 (2) | |
| What raidermetrics is | 3-4 (2) | 1 |
| 1. Installing raidermetrics | 5-8 (4) | 2 to 3 |
| 2. Your first analysis | 9-13 (5) | about 4 |
| 3. How every analysis works | 14-17 (4) | about 2 |
| 4. Which analysis? | 18 (1) | 1 |
| 5 to 15. The eleven analyses | 19-40 (2 each) | 2 each |
| 16. Common tasks | 41-48 (8) | about 8 |
| 17. jamovi's formula syntax, for students | 49-55 (7) | 6 to 8 |
| 18. When something goes wrong | 56-57 (2) | about 2 |
| How to cite, and the license | 58-59 (2) | 1 |

The first render of the guide's PDF had 75 pages. It came to 59 in five trial renders of the PDF alone: the shots capped at 3.0 in (2.7 in for an analysis's pair, 2.6 in for the tasks); the quick starts at 8.5 pt, so that the longest fits under its chapter's heading (at 9 pt five did not, each leaving a page with the heading alone); the "Which analysis?" table at 9 pt; the analysis's two shots one above the other in the PDF (Quarto's two-column layout split each marker list's Typst from its figure, and Typst refused the document); and no forced page break between the tasks, each of which had run a few lines past its page.

### 27.4 One source, passage by passage

- **Inserted from the manual's own files:** the eleven quick starts (`quickstart.yaml`, `rm_quickstart()`), the "Which analysis?" table (`rm_quickref_which()`), Chapter 23 whole (`{{< include /chapters/23-formula-syntax.qmd >}}`), each message's wording (`rm_message_shown()`), the citation (`R/cite.R`, `CITATION.cff`), the shots, captions and alt text (`shots.yaml`), and every label, section and default of the panel (the module's YAML, through `R/quickstart.R`).
- **Fragments:** 38 passages of the manual that the guide prints too moved to `manual/fragments/`, each replaced in its chapter by one include line: 5 from Chapter 1, 9 from Chapter 2, 10 from Chapter 3, 3 from Chapter 15, 2 each from Chapters 19, 20 and 22, 4 from Appendix A and 1 from the License page (`fragments/README.md` lists them). They were cut by line range with a script that checked each range's first and last lines and moved the bytes unchanged, except: Chapter 1's `min_app` and `jmo()` became `rm_min_app()` and `rm_jmo()` (`R/guide.R`), and the License page's and Appendix A's "this manual" became `rm_doc_noun()`, "manual" in the manual. The guide's sections that hold a fragment reuse the manual's section ids (`sec-install-*`, `sec-first-*`, `sec-how-*`), so a fragment's reference stays inside whichever document prints it.
- **New text, written once for the guide:** the home page; one line opening each chapter; the Econometrics menu paragraph; the opening line of "Reading the coefficients"; the Model section paragraph and the standard errors' opening line; the "Which analysis?" opening; the "In jamovi" line; the seven tasks' how-to steps and two readings (the marginal effects' number computed at build from Chapter 5's example call); the messages page's opening; and the 13 `fix` lines. Where a sentence would have repeated one of the manual's, it was taken from a fragment instead (one draft sentence on the `cluster_id` Notice was cut for that reason, since the shot's caption already states it).
- **Each document points to the other:** every guide chapter links to its manual chapter ("*For more, see Chapter N of the manual.*", computed); the home page gives the manual's address; the Preface gains a paragraph on the guide and Chapter 25 a sentence, each with the guide's address.

### 27.5 The messages of "When something goes wrong"

13, in `quick/guide.yaml`, each with its wording (from the analysis named), whether it stops the analysis, its `fix` and a link to its entry in the manual's Chapter 24: `note rows_dropped` and `note infinite_as_missing` (rows dropped, the commonest Notice, and its cause in a log of zeros); `rejection dep_constant` (Binary Regression's wording: Linear Regression gives a Notice instead) and `rejection too_few_observations` (a model that cannot be estimated from its data); `note collinear_omitted` (an omitted term), `note factor_single_level` and `note levels_absent` (a factor with one level, or levels with no rows); `rejection separation_complete` and `note level_predicts_perfectly` (perfect prediction, by a covariate or by a factor's level); `rejection not_converged` (no convergence); `rejection cluster_missing` and `note few_clusters` (clustered standard errors set up without a cluster variable, or with few clusters); `rejection weights_se_not_allowed` (weights with model-based standard errors, Binary Regression's general wording). `generate_catalog.R`'s header names the new field, and the generator, run once, rewrote `explanations.yaml` byte for byte.

### 27.6 The manual's invariance

- **Render 1** (the manual's web book alone, after the profile split and the first 21 fragments): 168 of 169 files byte-identical to render 0; `index.html` differed only in its last-modified date (December 7 to December 8).
- **Render 4** (the counted render): 140 of 169 files byte-identical to render 0; the others are the Preface (the guide's paragraph and the date), Chapter 25 (its sentence), `search.json` (the same two passages) and the 26 SVGs whose crops changed (Section 15). Chapters 1 to 3, 15, 19, 20 and 22, Appendix A and the License page, whose passages moved to fragments, are byte-identical.
- **The manual's PDF** has 582 pages against render 0's 584, from the 26 tighter crops. Its text, compared word by word as a multiset with numbers set aside, differs only by the Preface's paragraph and Chapter 25's sentence, table headers repeated (or no longer repeated) where a table's page break moved, and two hyphenations; the remaining differences are page numbers in the contents and references.
- **Coverage:** `options_map.R --check` exits 0 for all eleven analyses, and `coverage.csv` is byte-identical.

### 27.7 The checks

- **Renders:** render 2 rendered both web books and stopped at the PDF on `render.ps1`'s variable defect; render 3 rendered all but the guide's PDF (the layout defect) and is a trial only, since `quick/guide.yaml` was edited while it ran (standing rule 2); the five PDF trials followed; **render 4**, after the last edit to any file a render reads, rendered all four outputs, both PDFs with veraPDF UA-1 PASSED, stderr empty, in about 6 min.
- **`check_build.mjs`**, extended to the guide (Section 5), on render 4: **BUILD CHECKS PASSED**. 146 images on 51 pages, all with alt text, and 110 shots with alt; 3,641 internal links, none broken (31 manual pages, 20 guide pages); 134 links to the manual's site, checked against this build, none broken; 116 guide links to the manual, each with the number the manual shows; 0 unresolved references; the guide's redirect; 13 external addresses, 11 below 400 and the same 2 waiting for publishing; veraPDF PDF/UA-1 for both PDFs; 0 axe violations on 51 pages and no request to another host; 202 codes with explanations, 13 with a fix; the word scan: 0 hits in the guide (every web page whole, its PDF whole) and none outside Appendix C in the manual (PDF pages 575 to 580 of 582), 256 source files.
- **A negative control** on a scratch copy of render 4, with a wrong section number in a guide link, an unresolved reference, a site link to a missing anchor and the other package's name on a guide page: each of the four checks failed, each fault reported once.
- **Every check chunk passed** (a failing chunk stops the render): the guide runs Chapter 2's check against the committed reference through its fragment.

### 27.8 Choices a careful reader could have made differently

1. **The manual's chapter list moved** from `_quarto.yml` to `_quarto-manual.yml`, the default profile: Quarto joins a profile's lists to the base's, so this was the only way to give the guide its own chapter list in the same project. The manual's output is unchanged (Section 27.6).
2. **The guide's home page is `index.quick.qmd`,** since a book's home must be a root `index.*` file. The address bar shows `quick/index.quick.html`; `quick/` redirects there. Option (G), one `index.qmd` with profile-conditional content, would give `quick/index.html` but mix the two documents' front pages in one file.
3. **The manual's Chapters 1 to 3, 15, 19, 20 and 22, Appendix A and the License page were edited** (38 passages moved to fragments), beyond the prompt's "Preface and Chapter 25 for the cross-links", because single-sourcing required it. Each is byte-identical in the rendered web book.
4. **"this manual" in two fragments became `rm_doc_noun()`,** so the guide reads "this guide" on its license and citation page; the License page gained an R setup chunk for it.
5. **The guide's numbering:** the home page and the cite-and-license page are unnumbered; the eleven analyses are chapters 5 to 15, one file each, with no parts (parts would add three title pages to the PDF).
6. **The front page's sentence per analysis** gives the outcome it suits (`quickstart.yaml`'s `outcome`), not the module's `.a.yaml` description, which took two pages for the list alone.
7. **The guide's sections reuse the manual's ids** where they hold a fragment (`sec-install-*`, `sec-first-*`, `sec-how-*`), and the probability-weights task is `sec-how-weights`, so the fragments' references stay inside the guide.
8. **A link to the manual reads "Section N of the manual",** with the number read from the rendered manual, so the guide's render needs the manual's web book first.
9. **An analysis's second page** shows the two shots side by side on the web and one above the other in the PDF. Its captions are computed: the panel's is generic, and the results' names the marker of the table to read first.
10. **The PDF's sizing:** shots capped at 3.0 in (2.7 in for an analysis's pair, 2.6 in in the tasks); quick starts at 8.5 pt (the manual's Chapter 25 uses 9 pt); the "Which analysis?" table at 9 pt; no forced page break between the tasks. Five sections remain over their page targets (front page 2 against 1, Installing 4 against 2 to 3, First analysis 5 against 4, How every analysis works 4 against 2, cite and license 2 against 1); the whole guide is 59 pages, inside 45 to 60.
11. **The 13 messages** and their order (Section 27.5). `dep_constant` and `weights_se_not_allowed` are shown in Binary Regression's wording; the 13 `fix` lines are new text for the owner's review.
12. **Crops: only the 26 that make a shot fully clean were applied.** The 50 partial crops were left, since several would drop footnotes that the text discusses, and the clean retake replaces them. Seven of the 26 move the top edge up by 1 to 3 px (the agent checked that the strip is plain background).
13. **The audit was delegated to a read-only agent** (standing rule 11), which opened all 110 images. I viewed 2 original crops and 4 of the new crops myself, not all 110. Its six uncertain cases are listed for D6.
14. **New shots:** seven `-panel-filled` and two `-marginal-results`. The latter double as D3g's planned widened results shots for `binreg-marginal` and `fracreg-marginal`. Their `shots.yaml` entries are written in Section 15 for D6, not in `shots.yaml`, and they need the schema's `chapter` pattern widened.
15. **The clean mode's design** (Section 15): its CSS, its keeping the layout through `scrollbar-gutter` or padding, its focus, selection and pointer steps, and its test shots.
16. **`check_build.mjs` checks links to the manual's site against the build,** instead of listing them as waiting for publishing as before; the two repositories are still listed.
17. **`render.ps1` puts the guide's PDF in `_book/`,** beside the manual's, and gains `-Doc`.
18. **`generate_catalog.R`'s header gained two lines** naming `fix`, written into `explanations.yaml` too, so that the generator still rewrites the file byte for byte.
19. **`catalog.json` was restored, not regenerated:** the generator now reads 68 files of `R/` against the committed 67, stale since D5b's `R/00jmv.R`. For the owner.
20. **Render 3 counts as a trial only:** `quick/guide.yaml` was edited while it ran (standing rule 2). Render 4 is the counted render.
21. **The marginal-effects task reads Binary Regression's logit** (Chapter 5's example), and the standard-errors task uses Linear Regression's labels and choices, each named in the text.

### 27.9 The owner's decisions on D5d (2026-12-08)

1. **Approved,** with the 13 `fix` lines and all 21 choices of Section 27.8 accepted.
2. **One fix:** the two subsections of the guide's unnumbered "How to cite, and the license" printed as 18.1 and 18.2 in the PDF, the previous chapter's number (Typst numbers a heading not marked unnumbered; the web did not number them). Both are now unnumbered (`.unnumbered`), as on the web. The guide's other unnumbered sections were checked: the home page has no subsection, and the eleven "In jamovi" headings are marked unnumbered and print without a number in both formats.
3. **README.md, line 15,** gains the guide, in the wording the report proposed. CLAUDE.md's "Publishing" lists the guide's PDF among the GitHub Release's files.
4. **Left to D6:** `shots.schema.json`'s `chapter` pattern and `catalog.json`'s file count, recorded in Section 15.
5. **The commit and push** of D5d as "D5d: the raidermetrics Quick Start Guide", after a re-render and the build checks.

## 28. D5c result (2026-12-08)

D5c carried out MD-24 (Section 10.13) on `dev-1.5` from `52164dc`, from 11:24 AM to the report by the clock. jamovi and Stata were not used, and the installed module stayed `main`'s 1.4.1 build. Nothing in `validation/`, `uitest/`, `DESCRIPTION`, `jamovi/0000.yaml`, NEWS.md, `.github/` or a plan file changed; the analyses' versions did not change.

### 28.1 Preflight

jamovi was not running, and no other Claude Code session held the clone. `dev-1.5` and `origin/dev-1.5` were at `52164dc477220959d4c61661df2dd6cd7f121c2f`, the tree clean. The installed module was 1.4.1 (`Built:` 2026-12-06 19:51:07 UTC). Render 0 (both documents, web and PDF, 6.5 min) passed, both PDFs veraPDF PDF/UA-1, stderr empty, and `check_build.mjs` passed with D5d's figures.

### 28.2 The commits

| Commit | Group | What |
|---|---|---|
| `ea44bd2` | 1, the site and the names | the guide's home page `index.qmd` at the site's root and the Reference Manual's Preface `index.reference.qmd`; the manual rendered into `manual/_reference` and copied to `_book/reference`; `_book/quick/index.html`, a redirect to the root; `raidermetrics_reference_manual.pdf`; the names in both documents; `check_build.mjs`, `options_map.R` and `quickstart.R` for the new layout |
| `a965ddb` | 2, the References | `jamovi/00refs.yaml` with `rmguide` and `rmmanual`; `refs: [rmguide, rmmanual]` in the eleven `*.r.yaml`; `R/00jmv.R` and the eleven `R/*.h.R` regenerated (only the refs) |
| `dda511f` | 3, the limits | `manual/limits.yaml` (33 limitations, 26 out-of-scope items; the commit message says 25, a slip not amended), `R/limits.R`, a Limitations section in each analysis chapter, Chapter 3's two sections, the guide's page 19 (the cite page becomes 20), the `bad_argument` explanation corrected |
| `2eb086b` | 4, the appendices | Appendix B's sentence per Monte Carlo study (`manual/mc_studies.yaml`); Appendix E, "The bundled data sets" (`manual/datasets.yaml`, `chapters/e-datasets.qmd`); the Preface's five appendices; Appendix D's line on the guide |
| `5a1d8dc` | 5, the Preface and the records | the Preface's paragraph on how the statements were checked; README.md; CONVENTIONS.md Section 2, item 3; CLAUDE.md's "Publishing"; this file's MD-24 and present-tense sections |

### 28.3 The site and the names

- **The layout:** `_book/` is the site: the guide at its root (`index.html`, the guide's chapters in `quick/`), the Reference Manual in `reference/` (`reference/index.html` is Quarto's redirect to `index.reference.html`), `quick/index.html` a redirect to the root (a meta refresh, with a canonical link and a plain link), and both PDFs. A full render of the guide's book empties `_book`, so the manual renders into `_reference` first and `render.ps1` copies it in after any web render.
- **The home pages:** the guide's is `index.qmd`, so the root serves it directly; the manual's Preface became `index.reference.qmd` (Quarto requires a book's home to be a root `index.*` file).
- **The names:** the manual's web and PDF title "raidermetrics Reference Manual" (no subtitle); the Preface opens with the name and a paragraph "Start with the Quick Start Guide"; the guide's home page "This guide and the Reference Manual", the guide named as the place to start; the guide's links read "Section N of the Reference Manual", and its "Which analysis?" column is headed "Reference Manual"; Chapter 25 calls the guide the module's main document for users; Appendix A cites "raidermetrics Reference Manual" at `/reference/`.
- **The References entries:** "raidermetrics Quick Start Guide (edition 1.5.0)" at the root and "raidermetrics Reference Manual (edition 1.5.0)" at `/reference/`, in that order in each results file. The targeted tests (the round trip, the legacy files, zero-row init, library metadata, usage lines, the 1.5.0 module tests, ASCII): 33 tests, 5,000 expectations, 0 failed, 0 skipped, 0 warnings, as at D5b.
- **The D6 References items** (`jamovi_dev\d5b_work\ui_draft\`, D5b's originals kept in `jamovi_dev\d5c_work\ui_draft_d5b_original\`): two checks per item, the guide's with a new member `before` (its entry above the manual's), so 33 checks per series instead of 22. Whether jamovi lists a results file's references in the order of its `refs:` list is not verified; D6's targeted run settles it.

### 28.4 The limitations and what is out of scope

- **One source:** `manual/limits.yaml`, each entry with its analyses, its text (the Reference Manual's), a short form (the guide's, for limitations) and, where it rests on one, the message codes and options that implement it; the render stops if a code leaves the catalog or an option its `.a.yaml`.
- **Checked against the code:** a read-only audit checked the 36 draft claims (from the README of `release-1.4.1` and Section 26.11): 22 held, 9 held in part and 4 did not, each corrected before writing. What no longer held as 1.4.1's README said it: terms of three or more variables "not supported" (the Model Builder makes them; the analysis stops with "The model could not be estimated"); the exposure "cannot also be a covariate" (a rule of jamovi's panel, not of the estimator); Fractional Regression with no functional-form test (it has the link test); Tobit's "specification tests are not offered" (1.2.0 added them); Linear Regression's weights with model-based standard errors (HC3 is refused too since 1.5.0). The audit also found the manual's `bad_argument` explanation wrong (it said the panel cannot produce the message); it is corrected.
- **Left out on purpose:** the specific comparisons with Stata's and R's behavior (Appendix C's subject, stated there in general); run times as numbers (not checkable from the code; the text says "noticeably longer" and "much slower"); the messages the catalog already covers in full (few clusters, ratios too large to show, a missing main effect); the Monte Carlo figures of the README's own wording (Appendix B now computes its own).
- **Where they print:** each analysis chapter's Limitations section (id `sec-<analysis>-limitations`, since Tobit's chapter already had `sec-tobitreg-limits`), one paragraph: the analysis's own limitations, those of every analysis, and one sentence on what it and every analysis do not offer; Chapter 3's "Limitations every analysis shares" and "Out of scope"; the guide's page 19, one paragraph for every analysis and one for each, each ending with a link to its place in the Reference Manual.
- **The guide's page** is about 1.4 PDF pages at 9 pt, against the target of about one page: the guide has 61 pages, against D5d's 59. The first draft, with the full texts, took three pages; the short forms brought it to two.

### 28.5 Appendix B and Appendix E

- **Appendix B:** one sentence for each of the 18 studies with indicator files (`04`, `11`, `18`, `25`, `26`, `34`, `35`, `42`, `43`, `49`, `54`, `61`, `67`, `73`, `86`, `94`, `98`, `99`), its words in `mc_studies.yaml` and every figure read from the committed files: replications, the indicators compared and their agreement (all agree), the range of the 95% intervals' coverage and, where clustered fits exist, under clustered standard errors (dropped for panel regression, whose lowest coverage comes from estimators inconsistent in some designs, as its sentence says); the diagnostic tests' sizes, power and the ROC area's coverage; the score test's guard (sizes to two decimals). The render stops if a study with indicator files is not listed.
- **Appendix E, "The bundled data sets",** after Appendix D so that Appendix C keeps its letter: for each of the ten data sets, its rows (and clusters, or households and years) and a table of its columns with their values, read from the bundled file; what it holds and how it was drawn, in words without numbers; and the simulation script's lines that set its numbers, each found in the script, verbatim, at build. A check confirms that the shared predictors are identical in the eight cross-sectional data sets. The descriptions follow a read-only survey of the scripts: `sim_ols.omv` was saved in jamovi from script 00's and 07's values, not written by a script.

### 28.6 The renders and the checks

- **Renders:** render 1 (group 1), renders 2 to 4 (group 3, with two trial renders of the guide's PDF alone for the limits page), render 5 (group 4) a trial only, since CLAUDE.md, which Appendix C reads, was edited while it ran (standing rule 2), render 6 (group 4) and render 7 (group 5), each of the counted ones with both PDFs veraPDF PDF/UA-1 PASSED, stderr empty, about 7 min.
- **`check_build.mjs` on render 7:** BUILD CHECKS PASSED. 146 images with alt text on 53 pages, 110 shots with alt; 3,853 internal links (32 manual pages, 21 guide pages), none broken; 147 links to the site and 129 guide links to the Reference Manual, each with the number the manual shows; 0 unresolved references; the site's layout (the guide at the root, the two redirects); 13 external addresses, 11 below 400 and the same 2 waiting for publishing; veraPDF PDF/UA-1 for both PDFs; 0 axe violations on 53 pages and no request to another host; 202 codes with explanations, 13 with a fix; the word scan: 0 hits in the guide and none outside Appendix C in the Reference Manual (PDF pages 589 to 594 of 605), 262 source files.
- **Page counts:** the Reference Manual 605 PDF pages (D5d: 582), the guide 61 (D5d: 59).
- **Coverage:** `options_map.R --check` exits 0 for all eleven analyses, and `coverage.csv` is unchanged.
- **Every check chunk passed** (a failing one stops the render).
- **The full suite:** once, on `5a1d8dc`, pinned to the performance cores at High priority with 16 workers (each read back High, 65535), from 12:48 PM to 1:14 PM (26.3 min): **1,838 tests, 116,833 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes.". The counts equal D5b's (Section 26.8): D5c changed no test file, and the refs change regenerated only the results classes' `refs`, which no test counts.

### 28.7 For D5e, the owner's read and D6

- **D5e** audits the guide (MD-24, decision 5); the guide's PDF of render 7 is in `jamovi_dev\d5c_work\review\`.
- **Wording to fix in the fix pass:** Fractional Regression's out-of-scope list joins "the heteroskedastic fractional probit and beta regression and two-part models". *Note (the revision, 2026-12-08):* fixed, Section 28.8.
- **Present-tense mentions of "the user manual" outside D5c's files,** for the owner: REVIEWERS.md (line 3, with the root address, now the guide's; line 13), `uitest/README.md` (line 86), CONVENTIONS.md Section 6 (line 56), CLAUDE.md's order of the work (lines 540, 561, 587; the phase's name). CONVENTIONS.md Section 3 is still stale (Section 26.10). *Note (the revision, 2026-12-08):* updated but for CLAUDE.md's phase names and R_EQUIVALENTS.md, and Section 3 holds no such mention (Section 28.8).
- **D6:** the References items (two entries, `before`); the gate's report records both PDFs.

### 28.8 The owner's decisions on D5c, and the revision (2026-12-08)

The owner approved D5c with four changes before the push, applied as one new commit with this section, then a render and the build checks:

1. **Appendix B: each Monte Carlo sentence leads with the standard errors that match the study's design, then names what falls short and why,** every figure still read from the files. For each study, its summary file's coverage was tabulated by fit, design and term, and every coverage below 90% was traced to the study's design in its script's header and specification:
   - **Standard errors that treat correlated rows as independent:** the model-based, classical, HC1, HC3 and robust intervals of every clustered design (studies 04, 11, 18, 25, 26, 34, 35, 42, 43, 49, 54 design A, 61 and 67 design A), lowest for predictors or quantities that vary between clusters. In study 04 the classical intervals also assume a constant variance, which its errors do not have (their spread grows with x1). In study 49, Poisson's model-based intervals also assume that the variance equals the mean.
   - **A model other than the data's:** study 54's probit fits of logit-inflation data (design B), and its zero-inflated Poisson fits of counts with a cluster factor (design A). The script's header says that for both "the design values … are not the pseudo-true values, so their coverage is not 95%". **The 77.8% under clustered standard errors** is design A's inflation intercept. The cluster factor makes the counts overdispersed and adds zeros that a Poisson count would not have; the zero-inflated Poisson model, which has no term for it, takes part of them for structural zeros, so its inflation intercept centers above the design's −1.2, and the clustered intervals, right for the estimate's own spread, miss the design's value more often. The direction was checked outside the repository: 30 replications of design A's own draws (its seeds), fitted by `countreg_fit()`, gave a mean inflation intercept of −1.07 with the cluster factor and −1.25 without it (`jamovi_dev\d5c_work\zip_bias_check.R`). That check's numbers are not printed; the sentence gives only the direction.
   - **Estimators inconsistent in the design:** study 73's pooled OLS, between and random-effects estimates in designs A to D, where the unit effect is correlated with the covariates (0.0% at the lowest). In the same designs, the Mundlak correction leaves the bias of `educ_yrs`, time-invariant and correlated with the unit effect (67.0%).
   - **Other design reasons:**
     - In study 73, first differences with model-based standard errors treat the differenced errors as independent, though differencing independent errors correlates neighboring ones (89.0%). Its design E's pooled OLS, consistent there, has model-based intervals that ignore the errors' correlation within units (69.4%).
     - Study 67's design D has only 15 rows (85.0%).
   - **The standard errors that match the design** run a little below 95% at their lowest in the 40-cluster studies: 86.6% to 91.8%. The sentences say that clustered intervals run somewhat narrow with only 40 clusters, as the specification of study 86 says for its 50. That reason is the designs' cluster count; it is the specifications' own, not measured separately here.

   No low coverage lacked a design reason, so nothing stopped. `mc_studies.yaml` now gives each study a `lead` clause, `short` clauses and `also` clauses (rows chosen by fit, design and term). The render stops if a coverage below 90% falls in no clause, or if a clause's lowest row is not the term or fit its reason names (`min_term`, `min_fit`; study 18's x2, study 54's inflation intercept, study 86's clustered fits).
2. **The limits lists:**
   - **No "or" inside an item:**
     - "links other than the logit and the probit, such as the complementary log-log" and "frequency and analytic weights", in the owner's words;
     - "tests of heteroskedasticity and normality" (Ordered and Truncated Regression);
     - Tobit's two items, "Tobit models with heteroskedastic errors" and "Tobit models with non-normal errors";
     - "nonlinear panel models" and "dynamic panel models", split, and "beta regression" and "two-part models", split, so that the lists join normally ("A, B, C and D").
   - **"Penalized estimation for data with separation (such as Firth's method)"** replaces "penalized estimation for data whose estimates do not exist". It is listed only for the eight analyses whose estimators check for separation (`separation_*` codes): Binary, Ordered, Multinomial, Fractional, Poisson, Negative Binomial, Tobit and Interval Regression. It is not listed for Linear, Truncated or Panel Regression; Truncated Regression's existence check is not a separation check.
   - **The out-of-scope items are now 29,** against the first round's 26.
3. **The Preface:** "These checks make errors less likely but do not rule them out."
4. **The present-tense "user manual" mentions** now name the two documents:
   - REVIEWERS.md, all seven: line 3 links both documents, and the others name the Reference Manual's chapters;
   - `uitest/README.md`, line 86;
   - CONVENTIONS.md Section 6, line 56.

   CONVENTIONS.md Section 3 holds no such mention. The stale placement Section 26.10 named was Section 2, item 3, which group 5 updated. CLAUDE.md's phase names stay, as the owner said. **Not changed, for the owner:** R_EQUIVALENTS.md, line 3, which names "the user manual" twice, with the root address. The owner's list did not include it.

**Render 9** (after the last edit): both web books and both PDFs, each PDF veraPDF PDF/UA-1 PASSED, stderr empty, about 8 min; `check_build.mjs` BUILD CHECKS PASSED with render 7's figures (146 images with alt text on 53 pages, 3,853 internal links, 147 site links and 129 guide links to the Reference Manual, none broken or wrong, 0 unresolved references, the site layout, the same 2 addresses waiting for publishing, 0 axe violations, 202 codes, the word scan clean: PDF pages 590 to 595 of 606 in the Reference Manual), the Reference Manual 606 PDF pages and the guide 61. Every check chunk passed, among them the new one: no coverage below 90% outside a clause, and each clause's lowest row as its reason names it. The full suite was not rerun: the revision changed no file it reads (`R/`, `tests/`, `jamovi/`, `data/`, `validation/`, `manual/examples/`), only `manual/` text and helpers, MANUAL_SPEC.md, REVIEWERS.md, CONVENTIONS.md and `uitest/README.md`. The guide's PDF is in `jamovi_dev\d5c_work\review\`, replacing render 7's.

## 29. D5e and D5f (2026-12-08)

### 29.1 D5e, the audit

An independent audit of the Quick Start Guide and of the Reference Manual's passages added since D3f (the Limitations sections, Chapter 3's, Appendix B's sentences, Appendix E and the Preface), from 2:35 PM to 2:55 PM by the clock: a fresh session reading a separate clone at `bc4ab3c`, writing nothing, with four read-only helpers (the limits, the Monte Carlo sentences, the data sets and Preface, the screenshots). It checked every statement against the code, the specifications and the validation files, every link (144 into the Reference Manual), every image and placeholder, the writing standard and the PDF's layout. **56 findings** after merging duplicates: S1 4 and 1 module item, S2 10, S3 22, S4 8, S5 11. Its report is `jamovi_dev\reports\2026-12-08_1452_D5e.md`, with `jamovi_dev\d5e_work\findings.csv` and the helpers' notes.

### 29.2 D5f, the method

Each finding was treated as a claim and checked against the code, the specifications, the validation files or a run before any change, then resolved as exactly one of fixed, rejected (with the evidence), owner, D6 or module (`jamovi_dev\d5f_work\resolution.csv`, one row per finding, with the evidence checked and what was done). Fixes were grouped by cause: a catalog entry fixed once is fixed wherever it renders.

| Resolution | Findings |
|---|---|
| Fixed | 40: F-01 to F-04, F-06 to F-13, F-15, F-17 to F-19, F-22 to F-29, F-31, F-33 to F-37, F-42, F-46 to F-51, F-54 to F-56 |
| Module | 1: F-05 (the owner's decision 6) |
| D6 | 9: F-16, F-38 to F-41, F-43 to F-45, F-53 |
| Owner | 4: F-20, F-21, F-30, F-32 |
| Rejected | 2: F-14 (study 54's direction was checked at D5c's revision, Section 28.8, item 1); F-52 (the guide's "Which analysis?" column is headed "Reference Manual" and each cell reads "Chapter N of the Reference Manual") |

None of the 15 S1 and S2 findings was rejected but F-14.

### 29.3 The owner's decisions on D5e (2026-12-08), as applied

1. **Common tasks, marginal effects:** 16.1 names where **Average marginal effects** starts ticked and where it starts unticked (Linear and Panel Regression), and gives Tobit, Truncated and Interval Regression their own step: tick a quantity, with **Evaluated** for averaged or at the means; every label read from the module's YAML.
2. **Robust standard errors:** the shared Robust bullet (the guide's 3.4 and the Reference Manual's Chapter 3) says that in Tobit, Truncated and Interval Regression, and in the negative binomial and zero-inflated models, the estimates rely on the distribution, so robust standard errors do not repair a wrong one, with a link to Section 17.4. No other passage said robust standard errors hold generally if the mean is right; the others are specific to Linear, Fractional and Poisson Regression, where it holds.
3. **Appendix B's few-clusters clause:** removed from all eleven sentences (studies 04, 18, 25, 26, 34, 35, 42, 43, 49, 67 and 86), and study 86's `min_fit`, the one render check that enforced it ("the lowest under clustered standard errors"); the coverage figures are printed as read. Every other check is kept: the one that stops the render on a coverage below 90% that no clause explains, `min_term`, and the rest. Section 28.8, item 1, keeps its words as the record of D5c (rule 3 from 1.1.0); its last bullet's reason is withdrawn by this decision.
4. **The limits and Appendix E:** Negative Binomial Regression's weights take its overdispersion test (it has no goodness-of-fit statistics), Poisson's goodness-of-fit cells are left blank, and AIC and BIC are hidden in every likelihood analysis; "On overdispersed counts, test zero inflation with Negative Binomial Regression"; the weight's inclusion probability falls as x1 rises.
5. **The screenshot findings:** Section 15's D5f block names each, with the guide's nine shots made exact.
6. **The module message:** `term_too_many` (MODULE_1_5_0_SPEC.md Section 1.6, W39).
7. **`R_EQUIVALENTS.md`, line 3:** names the two documents with their addresses.

### 29.4 The commits

| Commit | What |
|---|---|
| `29c01b7` | 1, the module message: `R/terms_engine.R`, `R/ordreg_fit.R`, `R/terms_layer.R`; `test-module-1-5-0.R` and `test-terms-engine.R`; the catalog (203 codes, `source_files` 68), the explanations, every analysis chapter's list, Chapter 24's count, `limits.yaml`'s `two-variable-terms` |
| `137ffc3` | 2, the guide: F-01, F-06, F-08, F-15, F-18, F-29, F-36, F-37, F-42, F-46 to F-48, F-50, F-51 |
| `cd866b0` | 3, the Reference Manual: the limits (both documents), Appendix B, Appendix E, the Preface |
| this commit | 4, the records and one test: Section 15's D5f block, `quick/guide.yaml`'s pending descriptions, `R_EQUIVALENTS.md` line 3, this section, the status paragraph, MODULE_1_5_0_SPEC.md Sections 1.6, 2 and 5; and `test-ordreg-vary-terms.R`'s three-variable entry, now `term_too_many` (29.7) |

### 29.5 What changed, by place

- **The guide's text:** the home page tightened to one PDF page, each analysis's title linked to its page; 2.4's interval; 3.4's Robust bullet; the eleven quick starts' Defaults sentence (semicolons, "under" in parentheses, in both documents); each "In jamovi" line; 16.1, 16.2 and 16.6; two fixes on "When something goes wrong"; the Limits page through `limits.yaml`; the five "Screenshot to come" notes made exact.
- **`limits.yaml`:** 39 limitations and 28 out-of-scope items (D5c's revision: 33 and 29). New: `binreg-weights`, `separation`, `weights-ic`, `nbreg-overdispersion`, `trunc-limits`, `normal-model-trunc`; `count-weights-fit` narrowed to Poisson and `tobit-limits` to Tobit; `row-limits` removed (it repeated the limitation); `level-order`, `syntax-colon`, `ols-weights-hc`, `outcome-scale`, `fracreg-se`, `exposure`, `zip-overdispersion`, `normal-model`, `panel-gaps` and `panel-absorbed` reworded. `R/limits.R`: a list whose items hold a comma or a parenthesis is joined with semicolons, or, with two items, the plainer one first; a chapter's two scope sentences are two sentences; Chapter 3's list sentence reworded.
- **Appendix B:** the introduction (the standard-error types, with Negative Binomial's clustered and weighted fits named as the gap; the summary files; the size rules of studies 94 and 98; "most sentences"; "too few rows"); the replications per design where they differ (study 54: 500 of design A and 495 of design B) and "of each design" only where there are several; "as little as" only before a lowest among several; study 94's power; study 98's judged designs; the designs of 04, 49, 86 and 99.
- **Appendix E:** the introduction's seed sentence; E.1's weight and its "cross-sectional" wording; E.6's NB2 given the cluster; E.7's expected shares; E.10's income below zero; years without a separator and three significant figures with trailing zeros.
- **The Preface:** the PDFs from 1.5.0 on, with the Releases address; "It covers installing the module".

### 29.6 The retake list's additions

Section 15's D5f block: the weights label in `first-analysis` and `anatomy-panel` beside `ols-panel`; `poissonreg-results` first; four widened results shots (`tobitreg-results-wide`, `truncatedreg-results-wide`, `ordreg-marginal-results-wide`, `panelreg-results-wide`, the last marking Coefficients and Specification Tests); `ols-weights` for task 16.4; the nine guide shots made exact (Tobit's and Truncated's showing their limits, the Model section closed; Fractional's box label; the marginal-results markers off the table); two alt texts. The guide's pages still show nine "Screenshot to come" notes until D6.

### 29.7 The checks

- **Renders:** render 0 (the preflight), then renders 1 (commit 1), 2 and the guide-only renders 2b to 2i (commit 2: the home page's length, the title links, an asterisk in a label), 3, 3b (the manual alone) and 3c (commit 3), and render 4 on the final content, 5:36 to 5:43 PM; each with "Output created" for every book and PDF it rendered, veraPDF PDF/UA-1 PASSED for each PDF, and stderr empty. A guide-only render empties `_book`, so after renders 2h and 2i the manual's PDF of render 2 (whose sources had not changed) was copied back as `render.ps1` copies it.
- **`check_build.mjs` on render 4:** BUILD CHECKS PASSED: 146 images with alt text on 53 pages, 110 shots with alt; 3,857 internal links (32 manual pages, 21 guide pages), none broken; 149 links to the site and 131 guide links to the Reference Manual, each with the number the manual shows; 0 unresolved references; the site's layout; 13 external addresses, 11 below 400 and the same 2 waiting for publishing; veraPDF PDF/UA-1 for both PDFs; 0 axe violations on 53 pages and no request to another host; 203 codes with explanations, 13 with a fix; the word scan: 0 hits in the guide and none outside Appendix C in the Reference Manual (PDF pages 593 to 598 of 609), 262 source files.
- **Every check chunk passed** (a failing one stops the render), among them Appendix B's (no coverage below 90% outside a clause), Chapter 24's (203 codes) and the guide's new one in Common tasks (the three analyses without `ame`).
- **Coverage:** `options_map.R --check` exits 0 for all eleven analyses after each commit, and `coverage.csv` is unchanged.
- **Page counts:** the guide 61 PDF pages (D5c: 61; the home page back on one page, Common tasks one page longer), the Reference Manual 609 (D5c: 606).
- **The full suite,** pinned to the performance cores at High priority with 16 workers (each read back High, 65535):
  - **run 1,** 4:40 to 5:07 PM, on commit 3 with the commit-4 files the suite reads (`R_EQUIVALENTS.md`, `quick/guide.yaml`): 1,839 tests, 116,856 expectations, **2 failed**, 0 errors, 0 warnings, 8 skipped. Both in `test-ordreg-vary-terms.R`, which expected `bad_argument` for a three-variable entry in `varyTerms`, an expectation commit 1 missed (standing rule 3). The expectation is updated in commit 4, and the file passed alone with `test-ascii.R` (25 tests, 365 expectations, 0 warnings). The run does not count;
  - **run 2,** 5:08 to 5:36 PM (27.6 min), on the final content of every file the suite reads: **1,839 tests, 116,856 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes.". Against D5c's 1,838 tests and 116,833 expectations: one new test (17 expectations) and 6 more expectations in `test-terms-engine.R`; the vary-terms change is net 0.
- **The PDFs** of render 4 are in `jamovi_dev\d5f_work\review\`.

### 29.8 For the owner

The four owner items (F-20, F-21, F-30, F-32) and the wording table are in the D5f report, `jamovi_dev\reports\2026-12-08_1744_D5f.md`.

### 29.9 The owner's approval, with six changes (2026-12-08)

The owner approved D5f in the same chat: every other wording (W39 included), F-52's rejection, commit 4's test expectation and the report's choices as they stand. The six changes, made as a new commit on top of commit 4:

1. **The limits' lists (row 21 of the wording table):** no semicolons. No out-of-scope item holds a comma, a semicolon or a parenthesis, and `R/limits.R` stops the render if one does. Each aside became a sentence of its own, the item's new `note`, printed after the list that holds it:
   - the **Weights** button of jamovi's **Data** tab;
   - Firth's method;
   - the complementary log-log;
   - the conditional, mixed and nested logit;
   - "The link test is offered" (Fractional and Truncated);
   - NB1, now "the NB1 negative binomial model".

   A list reads "A, B and C". When an item holds "and" of its own, the list is bulleted instead: the list every analysis shares, and Binary, Ordered and Fractional Regression's lists. Interval Regression's two items now read "models for truncated samples and penalized estimation for data with separation", and Fractional's Papke and Wooldridge item comes last. The change reaches every place the catalog renders: the eleven chapters' Limitations, Chapter 3 (whose per-analysis list became one paragraph or bulleted list per analysis) and the guide's Limits page.
2. **F-20 (a):** `fragments/install-sideload.qmd` (both documents) adds "The module has been built and tested on Windows only; files for macOS and Linux are not offered."
3. **F-21 (a):** Negative Binomial Regression's table to read first is now "Incidence-Rate Ratios, the factor by which each predictor multiplies the expected count, then Dispersion and Overdispersion Test, how much more the counts vary than a Poisson model allows" (`quickstart.yaml`; the chapter's quick start, Chapter 25 and the guide). The fifth widened shot, `nbreg-results-wide`, is on Section 15's list. Until D6, the guide's page keeps `nbreg-dispersion`, which marks the last two tables.
4. **F-30:** the Preface reads "The book's statements about the module were checked against the module's code in independent reviews by separate AI-assisted sessions that did not write the text, the last in December 2026, and every finding was fixed or decided by the module's author." This is the owner's wording.
5. **F-32 (a):** E.8 states the minimum, "above a minimum of 250 thousand dollars". The figure is read at build, from the line of `validation/56_simulate_tobit.R` that the appendix prints, through `datasets.yaml`'s new `numbers` field. The render stops if the line, its number or a placeholder is missing. It is the one exception to the rule that the descriptions hold no number.
6. **F-14:** study 54's clause now rests only on committed files: "on design A the zero-inflated Poisson model has no term for the cluster factor, so the design's values are not what it estimates, and its clustered intervals covered {min} to {max}, the lowest for the inflation intercept". F-14's resolution changes from rejected to fixed.

**The checks.**
- **Render 5** (both documents, 7:16 to 7:23 PM) gave "Output created" for both books and both PDFs, veraPDF PDF/UA-1 PASSED for each, and stderr empty.
- **`check_build.mjs`** gave BUILD CHECKS PASSED, with the figures of 29.7 except two. The guide is now 62 PDF pages, and the Limits page takes three instead of two. The Reference Manual is 612, with Appendix C on PDF pages 596 to 601.
- **`options_map.R --check`** exits 0.
- **The suite was not rerun.** Only `manual/` and this file changed, and no test reads the changed files (`test-manual-examples.R` sources `manual/examples/`, which is unchanged).

## 30. D6 result (2026-12-08 and 09)

Release step 1 of 1.5.0 with the clean retake of every screenshot (Section 15). Stata was not used; nothing was pushed. The owner's decisions during D6: `nbreg-results-wide` cropped below the Incidence-Rate Ratios table's bottom rule, with the owner's caption; `ordreg-marginal` cropped to the panel and the left part of the results; 1280 × 860 for the shots whose content cannot fit at 1280 × 800 (Section 15, item 7); the References check's failure reported, not stopped for.

### 30.1 The version and the builds

- **The version:** 1.5.0 in `DESCRIPTION` and `jamovi/0000.yaml` (dated 2026-12-08), all eleven analyses at 1.5.0, `rm-edition` 1.5.0 in `manual/_quarto.yml`; `jmvtools::prepare()` changed only the version lines of the eleven `R/*.h.R` and `0000.yaml`. CITATION.cff is at 1.5.0; its `date-released` is left for release step 3. NEWS has the 1.5.0 entry (for the owner's approval). The README is unchanged.
- **The 2.7.41 build:** 55 entries, SHA-256 `5376e9d2…`, installed for the shots and the UI suite (`Built` 2026-12-09 02:39:28 UTC).
- **The 28.14 build:** 56 entries; built twice, in Part 1 (SHA-256 `9c41cabc…`) and for the References items (12:36 PM, `Built` 18:36:25 UTC), the two listings the same set in the same order.
- **Each listing** holds only `raidermetrics` under `R/` and no development file (hard rule 7); no `temp/` was left.
- **At the end:** main's 1.4.1 (`release-1.4.1`, `839aae7`) reinstalled in 2.7.41 from a clone (`Built` 18:55:20 UTC, 54 entries); `%APPDATA%\jamovi` restored from the snapshot taken before Part 1's first install, `identical: true` over 1,579 files (the modules folder differs from the snapshot only in the six build-stamp files of the reinstalled 1.4.1); the settings check passed (no `format` key).

### 30.2 The clean mode as built

`uitest/manual_shots.mjs` only (no change to `uitest/lib/` or `run.mjs` for it): `clean: true` at the top of `shots.yaml`; scroll bars drawn inside a crop made transparent at their own measured thickness, the layout proved unchanged on every shot (every visible scroll container's client size in every frame and every marked element's box, before and after); focus cleared by `blur()` in every frame, with no click; selections cleared; the pointer off the window and no `:hover`; each shot's element boxes (`<id>.rects.json`, drawn-on-top elements only) for the crop check; the privacy check fails a shot. Per-shot flags `keep_focus`, `keep_selection` and `window_height`. The window's height (item 7): set at launch and again after the steps, since jamovi grew a window set to 860 to 863 during the steps in every shot of the first trial, and checked as 1280 × H before the screenshot.

### 30.3 The retakes

| Run | When | Shots | Result |
|---|---|---|---|
| trials 1 to 6 | 9:52 to 10:09 PM | 3 | the driver's own checks fixed; trial 6 passed |
| first full | 10:09 to 11:13 PM | 135 | 129 taken; 6 failed, fixed in `shots.yaml` and retaken |
| run5 | 11:33 PM to 0:36 AM | 135 | 135 taken, 0 privacy hits; one duplicate raw pair (`first-analysis`, `ols-panel-filled`) |
| run6 to run14 | 12:03 to 12:33 PM, 2026-12-09 | 18 | after the crop review: the 860 shots, scroll changes, the `ols-weights` redesign and the duplicate resolved; every take passed |

**The final set:** 135 shots, 117 from run5 and 18 retaken; every raw PNG has its last take's SHA-256, no two are equal, and no take had a privacy hit. **At 1280 × 860 (12):** `tobitreg-panel-filled`, `ordreg-vary`, `ordreg-marginal-results`, `ordreg-marginal-results-wide`, `save-section` (Residuals whole, so the caption and alt stand), `nbreg-zi-results`, `binreg-marginal`, `nbreg-marginal`, `tobitreg-marginal`, `truncatedreg-marginal`, `intreg-panel-bounds`, `intreg-panel-brackets`. **The layout at 860:** each compared with its 800 take, element by element: every text-bearing element (109 to 332 per shot) has the same left edge and width to 0.5 px, and so has every pane container; no pane width or column layout changed.

**The crops,** checked for every shot: the element boxes (no element straddling an edge, nor cut by its own pane within 30 px of one); the ink across each edge; the References list at the end of every results pane (`li` elements, which the boxes do not hold, checked from the pixels: no entry cut between its lines; *note, D6b, 2026-12-10:* the entries are `jmv-reference` elements in shadow roots, not `li` elements, Section 31.5); every marker's center at least 27 px inside; and every image opened. What remains is by design: jamovi's own panes cutting a column or a scrolled box well inside the image; a footnote block that runs past the window ended at a whole note or at the table's bottom rule (`ordreg-results`, `panelreg-results`, `truncatedreg-results`, `tobitreg-results`, `poissonreg-summary`, `nbreg-results-wide`); `ordreg-marginal`'s table cut before its confidence interval (the owner's); the Q-Q plot's blank bottom margin (`ols-diagnostics-results`).

### 30.4 The checks on screen

- **Confirmed (5):** a filter using `VMEAN` (452 of 900 rows filtered); a filter on a computed variable gives jamovi's "Filters may not reference columns using 'V' or column functions"; `IFMISS` evaluates; a power of a factor gives the W34 message; a three-way term gives W39's `term_too_many`.
- **Contradicted (1):** the text that the weight variable may also be a predictor: once `w` is in Probability Weights it leaves the variable list.
- **Partly checkable (1):** two filters apply in sequence (Filter 2 blank on the rows Filter 1 removes); "kept only if it passes all" could not be checked (the driver could not focus the second formula box).

### 30.5 The quick starts in jamovi

11 of 11 passed (5:40 to 5:44 AM): each analysis opened from the menu path its quick start gives, the worked example's variables put where its Minimum steps say, no error, and the Coefficients table and the table it says to read first drawn with rows.

### 30.6 The UI suite

- **2.7.41, all eleven item files whole** (5:45 to 10:52 AM, 307 min; a first start at 5:44 matched no file, a tooling error of the chain, and checked nothing): 508 items, 6,171 checks, **22 failed**, every one a References check: D5.1.2 and D5.1.3 in each file. Every other check passed; 0 unrequested changes, 0 page errors, 0 "resize_image retry" and 0 "had lost the focus" lines; one helper gap (2.52 s, panelreg).
- **28.14, the References items** (`--items D5`, 12:37 to 12:54 PM): in each of the eleven files D5.1.1 passed and D5.1.2 and D5.1.3 failed, as in 2.7.41.
- **The References check's failure:** the links and the URLs a click opens are as expected; the entry's text is not found, because the method reads the list's lines with `innerText` on the `jmv-references` element and gets none (inferred, not verified: the entries are inside the element's shadow root, which Playwright's CSS locators pierce and `innerText` of the host does not). The check's code is D5c's draft as written (choice 7). Not fixed in D6, for the owner.

  *Note (D6b, 2026-12-10):* the inference is verified in both clients' source, and the check is fixed: `references()` reads each entry from its `span.ref` (Section 31.5).

### 30.7 The session

Session 1 throughout (`awake.csv`, 11,417 rows, 9:01 PM to 12:56 PM, no silence over 10 s): RDP until the console at 9:52:11 PM; a disconnect at 5:38:52 AM and RDP until the console at 5:40:18 AM; RDP from 11:58:29 to 11:59:34 AM, the console with LogonUI until 11:59:39, the console from then. No run was in progress during either RDP spell.

### 30.8 The documents

Rendered once on the final content (12:56 to 1:04 PM): "Output created" for both books and both PDFs, veraPDF PDF/UA-1 PASSED for each, stderr empty; every check chunk passed. `check_build.mjs`: BUILD CHECKS PASSED (167 images with alt text on 53 pages, 135 shots with alt; 3,857 internal links, none broken; 149 site links and 131 guide links to the manual; 13 external addresses, 11 below 400 and the same 2 waiting for publishing; 0 axe violations on 53 pages; 203 codes; the word scan 0 hits; CITATION.cff 1.5.0). The guide's PDF has 62 pages (D5f: 61), the Reference Manual's 622 (D5f: 609). `options_map.R --check` exits 0 and `coverage.csv` is unchanged.

**For the fix pass** (wording unchanged in D6): `nbreg-summary`'s alt names the Model Fit table and "the first rows of the Coefficients table, cut off", where the image starts at the Outcome Summary and shows Coefficients whole; the weight variable as a predictor (30.4); `quickstart.yaml`'s `read_first` for Panel Regression names Specification Tests, which fixed effects with the defaults hide; jamovi clips the Probability Weights box's label in its own panel.

*Note (D6b, 2026-12-10):* all four items are done in D6b (Section 31).

### 30.9 The full suite

Run once on the final content, 1:06 to 1:32 PM (26.5 min), pinned (`Rterm.exe` at High, affinity 65535; each of the 16 workers read back High / 65535), `TESTTHAT_CPUS=16`, `RM_VALIDATION_LIB` set: **1,839 tests, 116,856 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes.". The counts equal D5f's (Section 29.7): D6 changed no test and no R code but the version lines of the generated `R/*.h.R`, and no test counts the version.

### 30.10 The gate's instructions (1.5.0)

*Note (D6b, 2026-12-10):* updated for D6b: the commit to clone, the builds, the UI suite, the test counts and the projected time (Section 31). As written at D6, the clone was the head after D6's push, the `.jmo` listings D6's, and the UI suite expected D5.1.2 and D5.1.3 to fail in all 22 files.

CLAUDE.md, "Releasing a version", step 2, applies throughout, with standing items (a) to (f), K3, L5, M2, M3 and N3, and PATCH_1_4_1_SPEC.md Section 12 for every step not changed here.

- **The form:** 1.2.1's, from a fresh clone of the head of `origin/dev-1.5` after D6b's push (D6b's commit 4, the records), whose full hash the gate's prompt gives: the setup, `test_local()` inside the stall check, the full UI suite in 2.7.41 and 28.14, and the manual's build and checks; **no pipeline reruns**, but **script 27 alone** (`validation/27_r_readme_defaults.R`, which reads `R_EQUIVALENTS.md` from 1.5.0) into the scratch folder, its `27_r_readme_defaults.csv` compared byte for byte with SHA-256 `48e18887c386479fd53c9af678f75de1c2055df6b605a13dac2182def585be11`. No Stata, so no serial-number scan.
- **The folders** (under `%USERPROFILE%\Desktop\jamovi_dev\`): `gate_1_5_0` (created empty by the owner), `gate_1_5_0_scratch` (with the gate's `status.md`; `RAIDERMETRICS_REF_DIR` for script 27 and `test_local()`), `gate_1_5_0_lib` (`RM_VALIDATION_LIB`, in every command that starts R).
- **The legacy files:** the same 28 as 1.4.1's (PATCH_1_4_1_SPEC.md Section 12, with their SHA-256); 1.5.0 saves none. `node run.mjs --dry`: 508 items, 6,171 checks, 115 image checks.
- **Expected:**
  - `test_local()`: 1,840 tests, 116,868 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips; about 25 min, as the stall check's load;
  - the `.jmo`: 55 entries in 2.7.41 and 56 in 28.14, as D6b's listings (Section 31.7; the same as D6's), compared as a set and in order. D6b's builds of `b6ca9ea`: 2.7.41 SHA-256 `c02388f856786c938ab2fcaece1d742f30f8b1d35ff4a517411bedbce2d4e9d5`; 28.14 `5ce68e06682a84676e9f92cd3d348534877180ac0cccf5133e07e8333bb271a4` and `9640dc6dd2538254bed4a48a4a295ca55dd654efa57e9aafc92015b55b920389`. A build's hash changes with its build stamps, so the gate's builds are compared by their listings, not their hashes;
  - the UI suite: 508 items and 6,171 checks per series, every check passing, the References checks included (Section 31.5; D6b's 2.7.41 run passed all 6,171, and D5 alone passed in all eleven files in both series); the report counts the "resize_image retry" and "had lost the focus" lines, 0 expected;
  - the manual: `render.ps1` from the clone, with `RM_QUARTO`, `RM_JAVA_HOME` and `RM_MANUAL_LIB` set in the starting command to the copies in `jamovi_dev\tools\` (the clone's `..\tools` does not exist), "Output created" for both books and both PDFs, veraPDF PASSED for each, then `check_build.mjs`: BUILD CHECKS PASSED, with the same two addresses waiting for publishing; the PDFs' page counts as D6b's (62 and 622).
- **Projected time:** about 12.5 to 13 h: the setup and preflight 0.5 h, script 27 and the manual 0.3 h, the stall check 1 h, the UI suite about 310 min in 2.7.41 (D6's 307 min and D6b's 309.5 min whole) and 315 to 330 min in 28.14, the builds, installs and restores 0.5 h.

  *Note (release step 3, 2026-12-12):* the gate took **11 h 59 min** in one run, against this projection and the 12.5 to 13.5 h of the gate's prompt: the setup and preflight 20 min, script 27 and the manual 9 min, the stall check 1 h with `test_local()` 25.4 min, the UI suite 300.9 min in 2.7.41 and 309.2 min in 28.14 by `run.log` (308.4 and 316.1 min of wall time), the builds, reinstall and restore about 3 min. About 12 h is the better figure for a gate of this form (the owner's G3, item 5; Section 32).

## 31. D6b result (2026-12-10)

The fix pass after D6: Section 30.8's four items for the fix pass and Section 30.6's References check, with the owner's decisions 1 to 6 of 2026-12-10 and three more the owner made in D6b's chat: **(A)** every analysis's weights box relabeled, not only Linear Regression's; **(B)** `quickstart.yaml`'s shared "A misreading to avoid" lines edited once, so the Reference Manual's quick starts change with the guide's; **(C)** after the first labels were found still cut, "Probability Weights (Robust/Clustered only)" for nine analyses and "Probability Weights (Pooled, FE or FD only)" for Panel Regression. Stata was not used; nothing was pushed before the owner's approval.

### 31.1 The commits

`28bede8` (1, the labels with every copy and NEWS), `90ad0d9` (2, text decisions 1 and 2 and D6's three text items), `b6ca9ea` (1b, the other ten labels shortened, as the owner chose), `a0f93c4` (3, the References check, the welcome-view guard and the retakes) and commit 4 (the records), on `dev-1.5`.

### 31.2 The weights labels (decision 4; the owner's A and C)

| Analyses | Label at D6 | Label at D6b |
|---|---|---|
| Linear Regression (W12) | Probability Weights (HC1 and Clustered SEs only) | Probability Weights (HC1 or CR1 only) |
| Binary, Ordered, Multinomial, Fractional, Poisson, Negative Binomial, Tobit, Truncated and Interval Regression (W40) | Probability Weights (Robust and Clustered SEs only) | Probability Weights (Robust/Clustered only) |
| Panel Regression (W41) | Probability Weights (Pooled OLS, Fixed effects and First differences only) | Probability Weights (Pooled, FE or FD only) |

- **The rules, from the code:** `ols_fit()` takes weights only with `seType` `hc1` or `cluster` (HC3 refuses them); the other nine analyses refuse weights with model-based (OIM) standard errors; Panel Regression takes them with pooled OLS, fixed effects and first differences, with robust or clustered standard errors.
- **Why the old labels were cut:** jamovi 2.7.41 draws the panel's `div.silky-options-content` over a label that runs past about x = 566 in the panel, so a label can be at most about 255 px wide. The DOM's own sizes (`scrollWidth`, the clipping ancestors) do not see it: a DOM check called every label whole. Candidates were measured in a live panel by a hit test at the end of each label's text (`elementFromPoint`, with pointer events forced on for the test), in 2.7.41 and again in 28.14. The final labels are 214, 246 and 241 px, whole in both series; commit 1's "(Robust or Clustered only)" (260 px) and "(Pooled OLS, FE or FD only)" (267 px) were cut in both.
- **Every copy** (standing rule 3): the eleven `jamovi/*.u.yaml` (`jmvtools::prepare()` left `R/*.h.R` and `0000.yaml` unchanged), the eleven UI item files, the manual's Chapters 4 to 14, `fragments/how-boxes.qmd`, `options/shared.yaml`'s slot note, `coverage.csv`, `shots.yaml`, `test-module-1-5-0.R` (W12's test and a new test of all eleven labels), MODULE_1_5_0_SPEC.md's wording table (W12; W40 and W41 new, each with D6b's first form) and NEWS.md. No option, default or analysis version changed.
- **Left as written:** the earlier specifications' records of the old labels (PILOT_SPEC.md, LOGIT_SPEC.md, MULTINOMIAL_SPEC.md, FRACTIONAL_SPEC.md, COUNT_SPEC.md, TOBIT_SPEC.md, PANEL_SPEC.md), MODULE_1_5_0_SPEC.md Section 5's NEWS draft for D6, and this file's records of D3g, D5a and D5f (Sections 15 and 24); Section 15's two retake lists that name the old label have a dated note (rule 3 from 1.1.0).

### 31.3 The text (decisions 1, 2 and 6)

- **The causal clause, in the guide only** (decision 1): the eleven avoid lines of `quickstart.yaml` (shared with the Reference Manual's quick starts, the owner's B), `fragments/first-coefs.qmd` (shared with the Reference Manual, as the owner accepted) and `quick/16-tasks.qmd`'s marginal-effects task, in the owner's patterns. The rendered guide, web and PDF, has 0 hits for "would do", "what changing", "what would happen" and "causal". The Reference Manual keeps its own caveats: 11 hits for "what would happen" (the elasticity sentence of Chapters 4 to 14) and 13 for "causal" (each analysis chapter's caveat, two in Chapter 14 and one in Chapter 16).
- **The title** (decision 2): "jamovi's formula syntax", in both documents' tables of contents and in every cross-reference through `sec-formula-syntax`; also `manual/examples/formula.R`'s comment and this file's two outline tables (Section 4). The rendered documents have 0 hits for "for students".
- **D6's three text items** (decision 6): `nbreg-summary`'s caption and alt text now describe what the image shows; the weight variable sentence (`options/shared.yaml`, every analysis chapter) now says that a variable can be in only one box of the panel, so the weight variable cannot also be a predictor (Section 30.4's check), with no R-only statement on a jamovi page; Panel Regression's `read_first` names Specification Tests as shown under fixed effects once **Hausman test** is ticked, as the module's code has it (`panelreg_layer_fill_tests()`, `R/panelreg_layer.R`): with the defaults, fixed effects and cluster-robust standard errors, the table has no row and is hidden, with an INFO Notice on the F test, until **Hausman test** adds the row "Mundlak test (robust Hausman)". The longer wordings first drafted pushed the guide's Panel quick start off its heading's page (63 pages); the committed one keeps the guide at 62.

### 31.4 The welcome view and `formula-filter` (decision 3)

- **The guard:** in clean mode, `uitest/manual_shots.mjs` hit-tests jamovi's empty-results placeholder (the logo, `.version-separator` and `.version-text`, all inside `jmv-results`) and fails a shot in which any part of it is drawn inside the crop ("welcome view: …"); an empty results pane inside a crop is logged, not failed. The offline mode, `--welcome-check <folder of rects>`, runs the same test from the box files.
- **Over all 135 crops** (the final box files): 0 failed; 3 hold the placeholder covered by a dialog (`install-library`, `install-sideload`, `install-installed`); 11 meet part of the empty pane, with no logo or version text in the crop (`install-library`, `install-sideload`, `install-menu`, `install-installed`, `first-library`, `first-spreadsheet`, `plotted-values-window`, `syntax-menu`, `formula-compute`, `formula-transform`, `formula-functions`). Over D6's box files, before the retake, it failed only `formula-filter`.
- **`formula-filter`:** retaken with a new step, `widen_data`, which drags the divider between the spreadsheet and the results to the window's right edge (the owner's preferred method); crop (0, 160, 1266 × 640). The image keeps the Filter 1 box whole, the Filter 1 column with its ticks and crosses, and the status bar, with no results pane, logo or version text; its caption, alt text and marker stand.

### 31.5 The References check (decision 5)

- **The cause:** in 2.7.41 and 28.14 `jmv-references` builds its list in an open shadow root, one `jmv-reference` per entry, each with its own shadow root whose `span.ref` holds the entry's text and links; there are no `li` elements, and `innerText` of the host reads nothing. Verified in both clients' source and on screen.
- **The fix:** `references()` in `uitest/lib/jamovi.mjs` reads each entry's line from its `span.ref`, and the links and the link it follows from the same elements.
- **Not vacuous:** a scratch copy of the ols item file outside the repository, expecting edition 9.9.9, failed D5.1.2 and passed D5.1.3 (11:38 to 11:40 AM); the check read all four entries (jamovi, R, the guide and the manual at edition 1.5.0).
- **Item D5 alone:** 11 of 11 files passed in 2.7.41 (12:41 PM to 1:00 PM) and in 28.14 (6:21 to 6:41 PM), 3 of 3 checks each.
- **On screen:** `references-onscreen.png` (outside the repository), Linear Regression with its References list, the four entries whole; 0 privacy hits.

### 31.6 The retakes

18 shots, from `b6ca9ea`'s 2.7.41 build in clean mode (6:32 to 6:39 PM local, `shots3`): `first-analysis`, `anatomy-panel`, `ols-panel`, `ols-panel-filled`, `ols-weights`, `binreg-panel-filled`, `ordreg-panel-filled`, `mnreg-panel-filled`, `fracreg-panel-filled`, `poissonreg-panel`, `nbreg-panel`, `tobitreg-panel-filled`, `truncatedreg-panel-filled`, `intreg-panel-bounds`, `intreg-panel-brackets`, `panelreg-panel`, `terms-units-check` (every crop that shows a weights box) and `formula-filter`. 18 of 18 passed, 0 privacy hits, 0 duplicates, 0 helper gaps; every image opened, each label whole. Each crop differs from D6's only in the label's band (and `intreg-panel-brackets` in an icon's anti-aliasing at x 40 to 49), and the edge checks equal D6's; `formula-filter` has no element cut at an edge. The 135 raw PNGs are distinct.

### 31.7 The builds

- **2.7.41,** from `b6ca9ea`: 55 entries, SHA-256 `c02388f856786c938ab2fcaece1d742f30f8b1d35ff4a517411bedbce2d4e9d5`, `Built` 2026-12-10 18:31:01 UTC, installed for the retakes and the UI suite.
- **28.14,** from `b6ca9ea`: 56 entries; built at 12:29 PM (SHA-256 `5ce68e06682a84676e9f92cd3d348534877180ac0cccf5133e07e8333bb271a4`, `Built` 18:29:27 UTC) and again for its checks at 6:15 PM (SHA-256 `9640dc6dd2538254bed4a48a4a295ca55dd654efa57e9aafc92015b55b920389`, `Built` 2026-12-11 00:14:41 UTC); the two hashes differ by their build stamps.
- **Each listing** is D6's, the same set in the same order; only `raidermetrics` under `R/`, no development file (hard rule 7); no `temp/` was left. `28bede8`'s two builds, superseded, had the same listings.
- **At the end:** main's 1.4.1 (`839aae7`) reinstalled in 2.7.41 from its clone (`Built` 2026-12-11 00:42:02 UTC, 54 entries); `%APPDATA%\jamovi` restored from the snapshot taken before the first install, `identical: true` over 1,579 files (the modules folder differs from the snapshot only in the four build-stamp files of the reinstalled 1.4.1); the settings check passed (no `format` key).

### 31.8 The UI suite

- **2.7.41, all eleven item files whole,** 309.5 min: 508 items, **6,171 checks, every one passed**, the References checks included; 0 unrequested changes, 0 page errors, 0 "resize_image retry" and 0 "had lost the focus" lines; one helper gap (2.68 s, ols); 2 changes without a request (ols item 9 step 4, fracreg item 10 step 7, as at 0.11.0); stderr empty.

  | File | Checks | Run |
  |---|---|---|
  | truncatedreg | 323 | 1:00 to 1:19 PM |
  | tobitreg | 471 | 1:19 to 1:41 PM |
  | poissonreg | 837 | 1:41 to 2:21 PM |
  | panelreg | 568 | 2:21 to 2:48 PM |
  | ordreg | 602 | 2:48 to 3:18 PM |
  | ols | 490 | 3:18 to 3:45 PM |
  | nbreg | 898 | 3:45 to 4:28 PM |
  | mnreg | 584 | 4:28 to 4:59 PM |
  | intreg | 530 | 4:59 to 5:24 PM |
  | fracreg | 478 | 5:27 to 5:50 PM |
  | binreg | 390 | 5:50 to 6:13 PM |

- **The interruption:** the owner's RDP connection at 5:25:27 PM changed the session while fracreg ran; the runner stopped it, `RESULT: NOT RUN` at 5:25:38 PM, with its 56 recorded checks passing and the restore identical, and binreg did not start. The owner kept the nine files that had passed and had fracreg and binreg run whole, each as its own file, once the session was back on the console (5:27:18 PM).
- **28.14:** item D5 in all eleven files (31.5).

### 31.9 The session

Session 1 throughout (`awake.csv`, 5,504 rows, 11:03:08 AM to 6:43:36 PM, no silence over 6 s): RDP until the console at 11:21:27 AM; RDP from 12:19:05 to 12:21:20 PM, while the owner answered in chat, with no run in progress; the console from 12:21:30 PM; the owner's RDP connection at 5:25:27 PM (31.8); the console from 5:27:18 PM to the end. Every row on the console shows state Active, desktop `Default` and LogonUI `False`.

### 31.10 The documents

Rendered on the final content (9:42 to 9:49 PM): "Output created" for both books and both PDFs, veraPDF PDF/UA-1 PASSED for each, stderr empty; every check chunk passed. `check_build.mjs`: BUILD CHECKS PASSED (167 images with alt text on 53 pages, 135 shots with alt; 3,857 internal links, none broken; 149 site links and 131 guide links to the manual; 13 external addresses, 11 below 400 and the same 2 waiting for publishing; 0 axe violations; 203 codes; the word scan 0 hits; CITATION.cff 1.5.0). The guide's PDF has 62 pages and the Reference Manual's 622, as at D6. `options_map.R --check` exits 0.

### 31.11 The full suite

Run once on the final content, 9:51 to 10:16 PM (25.5 min), pinned (`Rterm.exe` at High, affinity 65535; each of the 16 workers read back High / 65535), `TESTTHAT_CPUS=16`, `RM_VALIDATION_LIB` set: **1,840 tests, 116,868 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes.". Against D6's 1,839 tests and 116,856 expectations (Section 30.9): one new test, "every analysis's weights box has its 1.5.0 label (W12, W40, W41; D6b)", with 11 expectations, one per analysis, and one more expectation in W12's test (`expect_false` on the D6 label "HC1 and Clustered SEs only"). D6b changed no R code. Each changed test file was run alone first with `test-ascii.R`, with 0 warnings (rule 11 from 1.1.0).

## 32. Gate result (release step 2, 2026-12-11 to 2026-12-12)

**PASSED, in one run** (the owner's G1, 2026-12-12), in Section 30.10's form, from a fresh clone of `4f0f181` (D6b's commit 4) in `gate_1_5_0`, with `gate_1_5_0_scratch` and `gate_1_5_0_lib`. It ran from the clone at 1:31 PM on 2026-12-11 to GATE DONE at 1:30 AM on 2026-12-12: **11 h 59 min**. Stata was not used, so there was no serial-number scan. The report is `jamovi_dev\reports\2026-12-12_0131_gate_1_5_0.md`. Every UI file passed on its first attempt, nothing stopped the chain, and no tool was edited during the run.

### 32.1 The parts

| Part | Result | Time |
|---|---|---|
| Setup and preflight | the clone from `raidermetrics-dev.git` (G2, choice 1), `.Rprofile`, `npm ci --no-update-notifier`, the validation library (74.6 s, jmvcore 2.7.35); only jamovi 2.7.41.0 and 28.14.0.0 installed; standing item (b): no Creative Cloud or Killer process, the seven services Manual, `\Launch Adobe CCXProcess` and `\Adobe Acrobat Update Task` Disabled, the Acrobat DC helpers and `AdobeARM.exe` recorded (G2, choice 3); the settings check; the 28 legacy files, 28 of 28 SHA-256 equal to PATCH_1_4_1_SPEC.md Section 12's; `uitest/expected.R` alone, 0 source errors; `run.mjs --dry`, 508 items, 6,171 checks and 115 image checks, every file equal to D6b's | 20 min |
| Script 27 and the manual | script 27 alone (12.6 s): its `27_r_readme_defaults.csv` has SHA-256 `48e18887…5be11`, equal to the committed file. `render.ps1 -OutputDir` the scratch folder (G2, choice 4; 7.0 min, Quarto 1.11.9, veraPDF 1.28.2): "Output created" for both books and both PDFs, veraPDF PDF/UA-1 PASSED for each. `check_build.mjs`: BUILD CHECKS PASSED (167 images with alt text on 53 pages, 135 shots with alt; 3,857 internal links, none broken; 149 site links and 131 guide links to the manual; 0 unresolved cross-references; 13 external addresses, 11 below 400 and the same 2 waiting for publishing; 0 axe violations; 203 codes; the word scan 0 hits; CITATION.cff 1.5.0). The guide has **62** pages and the Reference Manual **622** | 9 min |
| The stall check, 1 h | the console confirmed at 1:59 PM; `test_local()` pinned and parallel: **1,840 tests, 116,868 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips**, stderr only "Starting 16 test processes."; `hold_awake`'s largest gap 6 s | 1 h; `test_local()` 25.4 min |
| UI suite, 2.7.41 | passed whole on the first attempt: 508 items, 6,171 checks, 115 image checks; every file identical to D6b's run (11 of 11) | 300.9 min by `run.log` (308.4 min of wall time) |
| UI suite, 28.14 | passed whole on the first attempt: 508 items, 6,171 checks, 115 image checks; every file identical to the gate's 2.7.41 run (11 of 11), 2.8% slower | 309.2 min by `run.log` (316.1 min of wall time) |
| Builds, reinstall, restore | the two builds below, each listing equal to D6b's as a set and in order; `NEWS.md` (and in 28.14 `README.md`) byte-identical to the clone's; only `raidermetrics` under `R/`, no development file, no `temp/`; `main`'s 1.4.1 reinstalled from a fresh clone (G2, choice 5; 54 entries, its listing the 1.4.1 gate's); the restore `identical: true` over 1,579 files, `modulesChanged` the six build-stamp files of the reinstalled 1.4.1; six settings checks, no `format` key | about 3 min |

### 32.2 The UI suite, all 22 files

- **No NOT RUN** and no rerun; 0 screenshot failures; the runner's restore identical after every file; Node's stderr empty.
- **The References checks** (D5.1.1 to D5.1.3) passed in all 22.
- **Option changes:** 0 unrequested, 0 lost or unanswered; only the known two without a request in each series (ols item 9 step 4, fracreg item 10 step 7).
- **`run.log`:** 0 "resize_image retry" lines, 0 "had lost the focus" lines and 0 page errors.
- **Helper gaps over 2 s:** 3, recorded and not stopped for (G2, choice 8): 2.56 s in 2.7.41 panelreg and 2.65 s in 2.7.41 binreg, each during the quit before item X2; 2.44 s in 28.14 ols, just after item 12's save step.
- **Holds over 15 s:** 16, of 32.5 to 38.4 s: 15 at a file's end, while the runner restored, and 1 at a file's start (2.7.41 ordreg, 32.5 s); none during an item.
- **The session:** every `monitor.csv` row state 0, Console, Default, not locked, LogonUI false; `foreground` named VS Code in every row, with no jamovi and no `PickerHost.exe` row. `hold_awake`: 8,582 rows over the whole gate, all session 1, Console, Active, Default, LogonUI False, the largest gap 6 s: no silence over 10 s.

### 32.3 The builds and the 1.5.0 reference listings (G3, item 6)

| Build | SHA-256 | Bytes | Entries | `Built` (UTC) |
|---|---|---|---|---|
| 2.7.41, `raidermetrics_1.5.0.jmo` | `0277ED3F…` | 4,178,199 | 55 | 2026-12-11 21:00:44 |
| 28.14, `raidermetrics_1.5.0.jmo` | `A96C5FF0…` | 4,180,378 | 56 | 2026-12-12 02:10:52 |
| 2.7.41 reinstall of `main`'s 1.4.1 | `FBF73792…` | 4,159,911 | 54 | 2026-12-12 07:28:52 |

**The 1.5.0 reference listings** are the gate's, kept outside the repository in `%USERPROFILE%\Desktop\jamovi_dev\gate_1_5_0_scratch\ui\`, each in the archive's own order and equal to D6b's listing of `b6ca9ea` in order:
- `jmo_2.7.41_listing.txt`: 55 lines, SHA-256 `f2a475d6c86a8599db56fe50a50d2751058a3cc39abe47a7037084042af3d282`;
- `jmo_28.14_listing.txt`: 56 lines, SHA-256 `e46685b3ede52935481db7ac859d067c14f38b464ededd53d2018e01f71bcd46`.

Nothing from the gate, its tooling included, is copied into the repository.

### 32.4 The owner's decisions on the gate (2026-12-12)

- **G1.** The gate is accepted as PASSED in Section 30.10's form.
- **G2.** The gate's eight choices are accepted: (1) the clone from `https://github.com/DJLacombeTTU/raidermetrics-dev.git`, where `dev-1.5` lives, since `DJLacombeTTU/raidermetrics.git` is the public package repository; (2) `hold_awake` restarted after 47 s with the clone's own copy, both logs kept; (3) `AdobeARM.exe` recorded without stopping: Acrobat itself started it, not the disabled task, and no `hold_awake` silence over 10 s occurred; (4) the render with `-OutputDir` in the scratch folder, its intermediate products left, ignored, in `manual/`; (5) the reinstall of 1.4.1 from a fresh clone of `main`; (6) the comparisons recorded as notes; (7) a listing that differed only in order would have stopped the build stage; (8) the three helper gaps recorded, not stopped for.
- **G3.** The documentation findings: (1) the gate's instructions name the repository by its URL; (2) the report lists "helper gaps over 2 s, each with its item and step; holds over 15 s, each placed at the file's start or end"; (3) Acrobat is closed before a gate, and the preflight records any `AdobeARM.exe` process and asks the owner to close Acrobat before the console step, the machine still not changed by the gate; (4) N3's expected ignored outputs add the manual's render products; (5) about 12 h for a gate of this form. Items 1 to 5 are in CLAUDE.md, "Releasing a version", step 2; item 6 is Section 32.3.
- **G4.** The times, below.
- **G5.** `CITATION.cff`'s `date-released` is set to the tag's date (Section 33).

### 32.5 The times (G4)

| Part | Time |
|---|---|
| Setup and preflight | 20 min (`expected.R` and `--dry` 11.5 min of it) |
| Script 27 and the manual | 9 min |
| `test_local()`, inside the 1 h stall check | 25.4 min |
| UI suite, 2.7.41 | 300.9 min by `run.log` |
| UI suite, 28.14 | 309.2 min by `run.log` |
| Builds, reinstall and restore | about 3 min |
| **In all** | **11 h 59 min** |

Against the projected 12.5 to 13.5 h of the gate's prompt (Section 30.10: 12.5 to 13 h). About 12 h is the better figure for a gate of this form, as at 1.4.1.

## 33. Release step 3 result (2026-12-12)

- **The commit,** one on `dev-1.5`, "1.5.0: release step 3 (gate recorded, documentation, CITATION date)":
  - this file: the status line and the phase list at the top, Section 32, this section, and dated notes in Sections 7, 8, 26.9 and 30.10 and on the "Read with" list. The owner accepted the step's choices on the CLAUDE.md sentence, REVIEWERS.md's sentence, this note on "Read with", the form of `CITATION.cff`'s line and the Acrobat helpers recorded at the preflight;
  - MODULE_1_5_0_SPEC.md: its status line;
  - CLAUDE.md: the opening paragraph's 1.5.0 sentence; "Releasing a version", step 2, with G3's items 1 to 5 and the gate's times; "Version 1.4.1"'s order of the work, its item 2 done; a new "Version 1.5.0", with the order of the work after it;
  - REVIEWERS.md: its present-tense counts, 508 items with 6,171 checks and 1,840 tests with 116,868 expectations, and 1.5.0's 11 items;
  - `CITATION.cff`: `date-released: "2026-12-12"` (G5), added after `version:` and quoted, since the file had no such line and the schema check reads an unquoted date as a date, not a string;
  - `manual/chapters/d-changes.qmd`: Appendix D's release date (below), the one change in `manual/`, authorized by the owner in this step.
- **Unchanged:** README.md and NEWS.md, which the gate showed nothing stale in; `uitest/README.md`, the rest of `manual/` and every plan file. Nothing in `R/`, `jamovi/`, `inst/`, `data/`, `tests/`, `uitest/`, `validation/` or `DESCRIPTION`, `jamovi/0000.yaml` included, and no reference or output. Nothing in `manual/` ships in the `.jmo` (Section 9).
- **Appendix D's release date** (the owner, 2026-12-12). The first render of this step printed "Module version 1.5.0, released 2026-12-08." in Appendix D: `d-changes.qmd` took the date from `jamovi/0000.yaml`, which release step 1 sets before the gate (D6, 2026-12-08), while `CITATION.cff` now gives the tag's date. Appendix A and the guide's "How to cite" print only the year, so nothing else showed a full release date. The owner chose neither to accept the difference nor to change `0000.yaml` or `CITATION.cff`, but to have Appendix D read `CITATION.cff`'s `date-released` for the current edition, used only when `CITATION.cff`'s `version` equals the edition (`rm_edition`); otherwise the entry reads "Module version <v>." with no date. A check of the logic: 1.5.0 gives 2026-12-12; another edition, a missing file and a file without `date-released` give no date.
- **The renders,** both of the whole site and both PDFs, from this step's working tree, each with "Output created" four times, veraPDF PDF/UA-1 PASSED for each PDF, stderr empty, and `check_build.mjs` BUILD CHECKS PASSED (167 images with alt text, 3,857 internal links, 149 site links and 131 guide links, 0 unresolved cross-references, 13 external addresses with the same 2 waiting for publishing, 0 axe violations, 203 codes, 0 hits in the word scan, CITATION.cff 1.5.0 equal to DESCRIPTION), the guide 62 pages and the Reference Manual 622:
  - **first,** after the Markdown and `CITATION.cff` changes (9:35 to 9:42 AM): Appendix D read "released 2026-12-08";
  - **second,** after the change to `d-changes.qmd` (10:05 to 10:13 AM): Appendix D reads **"Module version 1.5.0, released 2026-12-12."**, on the web and in the PDF, and `2026-12-08` appears in neither document's pages or PDF. `2026-12-12` is printed only there; the web pages' `dcterms.date` tag, Quarto's `date: last-modified` from the newest source file, is not a release date. The colophon gives the build date.
- *Note for the next release (release step 3 of 1.5.0, 2026-12-12):* Appendix D prints a release date only when `CITATION.cff`'s `version` equals the edition. So **whatever change sets `CITATION.cff`'s `version` to the next edition also removes its `date-released`**: left in place, 1.5.0's 2026-12-12 would print as the new version's date. Until release step 3, then, the current edition's entry reads "Module version <v>." with no date, in the gate's render too. Release step 3 sets `date-released` to the tag's date, as here, and Publishing renders from the tag, so the published documents print it.
- **The full suite,** once, on the step's final content (the Markdown, `CITATION.cff` and `d-changes.qmd`, none of which a test reads), 10:14:47 to 10:40:05 AM (25.3 min), pinned (`Rterm.exe` at High, affinity 65535; each of the 16 workers read back High / 65535), `TESTTHAT_CPUS=16`: **1,840 tests, 116,868 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes."; the working tree's status the same before and after. Only this paragraph was written after the run.
- **After the commit:** `main` is fast-forwarded to `dev-1.5` and tagged `release-1.5.0` (annotated), and `main`'s 2.7.41 build is built and installed (hard rules 2 and 7), its listing compared with the gate's. The hashes, the build record and the pushes are in the release step's report (`jamovi_dev\reports\`).

## 35. 1.5.1 (patch)

A patch release under standing rule 7, on `patch-1.5` from `release-1.5.0` (`e12aa7a`), phase P1 (2026-12-12 and 13). It fixes how the module treats a value computed in floating point that lands a unit or so in the last place away from the whole number, the equal value or the boundary it stands for. Numbered 35 because Section 34 (D8) is on `dev-1.5` only; the merge into the next development branch keeps both. The report is `jamovi_dev\reports\2026-12-13_*_P1.md`.

### 35.1 Where it comes from

- **R10a** (`jamovi_dev\reports\2026-12-12_2020_R10a.md`) found every check READY for the jamovi library submission except F5: on macOS, Panel Regression's fixed-effects manual example differed by Inf after a CSV round trip.
- **R10b** (`jamovi_dev\reports\2026-12-12_2119_R10b.md`) found F5 to be a test artifact: `syntax_table_diff()` compared text cells that read as numbers (an estimate column that also holds "omitted") as strings, so a changed 15th digit read as Inf. It also found that *computed* data can flip exact decisions in several analyses, two of them into uncoded R errors, and prototyped five fixes (R10b's Part 3.1 table, rows 1 to 20).

### 35.2 The owner's decisions (2026-12-12)

1. **Fix before the submission:** 1.5.1, a patch release; the library submission follows its release and publishing.
2. **The tolerance,** as first set: within 1e-9 × max(1, |value|), the snapped value used from there on. *Revised in P1 (the owner, after P1's first stop, 2026-12-12):* two tiers (below), because the first rule snapped a genuine share of 1.667e-10 (`sim_fractional`, row 1801) to 0 and changed all five Fractional examples.
3. **The scope:** R10b's rows 4, 5, 6, 7 and 8 and four more, 16, 17, 10 and 11; Truncated Regression's truncation points added to row 11 in the revision; row 18 if `unique()` there acts on computed doubles (it does: a numeric code column, a jamovi Decimal variable or a computed one, so it is in). Not in scope: row 15 (a niche) and the knife-edge decisions of row 20, known and accepted. The bundled data's output must stay byte-identical.
4. **F5's test helper** compares text cells that read as numbers numerically.
5. **The documents are edition 1.5.1:** `rm-edition`, `00refs.yaml`'s two entries, Appendix D (the 1.5.0 entry gets its version, and a new current entry), `CITATION.cff` at 1.5.1 with `date-released` removed (Section 33's note; release step 3 sets it).
6. **The Reference Manual states each rule where its decision is described;** the guide only where it already states the rule (it states none of these: no affected code has a guide `fix`).
7. **The versions:** the module 1.5.1 (`DESCRIPTION`, `jamovi/0000.yaml`, dated 2026-12-12); every analysis stays 1.5.0.
8. **NEWS:** a 1.5.1 entry for users, drafted for the owner's approval.

### 35.3 The rule (`R/tolerance.R`)

| Tier | Rule | Where | Why |
|---|---|---|---|
| 1, whole and equal | within `rm_tol` × max(1, \|value\|), `rm_tol` = 1e-9 | counts (row 6); a numeric ordered or multinomial outcome (row 8); the panel time (row 4, on the scale 1, its existing check); the panel weights within a unit (row 16); interval point bounds (row 7); a numeric bracket code (row 18) | these values are whole or equal by their meaning, so a tolerance far above rounding noise and far below any real difference fits |
| 2, boundaries | within `rm_tol_boundary` × max(1, \|boundary\|, max \|x\| over the analysis sample), `rm_tol_boundary` = 64 × `.Machine$double.eps` (about 1.4e-14) | Fractional's 0 and 1 (row 10); Tobit's limits (row 11); Truncated Regression's truncation points (row 11, the revision); the log's domain at 0, for the variable being logged (row 17) | a value near a boundary can be genuine data (a share of 1.667e-10; a positive 1e-10 under a log), so only rounding noise is snapped |

A value within its tier's tolerance is snapped and used as snapped everywhere after: the fit and every rebuild of its sample (the panel diagnostics and plot context, Tobit's and Truncated Regression's diagnostics). Any other value is used as given. No message is new or reworded; the existing ones fire in fewer cases.

### 35.4 The decision table

| R10b row | Decision | 1.5.1 |
|---|---|---|
| 4 | panel time: duplicates, time effects, balance | tier 1 (scale 1) after the existing check, in `panelreg_fit()`, `panelreg_diag_design()` and the panel plot context |
| 5 | Wooldridge's test: which differenced columns enter | FD's rule for an unchanging column (`max |ΔX| > 1e-10 × max(1, max |X|)`) |
| 6 | count outcome | tier 1 in `countreg_outcome()`, before the negative check; every caller uses its `y` |
| 7 | interval point bounds, `bounds_order` | tier 1 in `limreg_interval_bounds()` (two-variable mode): bounds within the tolerance, either order, are a point at the lower bound |
| 8 | numeric ordered and multinomial outcome | tier 1 in `ordreg_outcome()`, `mnreg_outcome()` and `outcome_labels_present()` |
| 10 | Fractional's range and boundary groups | tier 2 in `fracreg_outcome()` |
| 11 | Tobit's limits; Truncated Regression's truncation points | tier 2 in `limreg_limit_y()`, used by `limreg_fit()` and `limreg_diag_design()` |
| 16 | panel weights within a unit | tier 1 in `panelreg_unit_weights()`, used by `panelreg_fit()` and the plot context |
| 17 | log domain | tier 2 in `terms_design()` and `te_dep_apply()` |
| 18 | numeric bracket codes | tier 1 in `limreg_bracket_bounds()` |
| 15 | `te_identified` at a computed mean | known and accepted (a niche: a non-identified product column and a centered covariate) |
| 20 | knife-edge decisions (eigenvalue signs, separation and boundary searches, convergence, exact-fit rules, HC3 leverage, `vcov_rank`) | known and accepted: tolerances well above rounding noise, or a continuous quantity's sign; R10b's perturbation study saw none flip |
| 1 to 3, 9, 12 to 14, 19 | safe, no visible effect or not observed (R10b) | unchanged. Row 9 (multinomial) does flip in 1.5.0: R10b's run stopped on a missing `baseLevel` in both builds; with `baseLevel = NULL` the computed case stops with an empty-cell rejection (P1's cases) |

### 35.5 The invariance (decision 3)

- **First rule (one tier, 1e-9):** the 81 examples' numbers hashed `0821CFDD…`, not `5B43AF7B…`: 782 cells of the five Fractional examples differed (row 1801 counted at 0, 296 → 297), every other example byte-identical; the structure identical. P1 stopped (`jamovi_dev\reports\2026-12-12_2210_P1.md`).
- **Two tiers:** R10a's `xplat_numbers.R` on the patched package: 81 examples, 16,543 cells, 0 errors, SHA-256 `5b43af7b7ed5848290c1d02dd6e2d6e19efb1670118e3460ccd9515382a6ab43`, equal to the release build's; R10b's structure (`perturb.R`, one replicate): 8,964 lines, `identical()` to the release build's. `test-examples-pinned.R` pins both: the numbers' hash and the structure lines' SHA-256 `54caca56a48475eca40eaa3490aca9f381109e8e50c57edfdb98e930d960a62b`, computed with the test's own helpers on the release build and on the patched build, equal.

### 35.6 The cases, before and after

P1's `cases.R` (`jamovi_dev\p1_work\cases.R`; outputs `p1_work\cases\`) builds each row's computed data and the exact data and runs both on the release build (before) and the patched build (after). After: 27 of 27 comparisons agree with the exact data (structure line for line, every number equal: largest difference 0), and the genuine values are used as given (a 1e-10 under a log runs; row 1801's 1.667e-10 stays).

| Row | Case | 1.5.0 | 1.5.1 |
|---|---|---|---|
| 4 | time computed in half the units, FE with time effects | R error "Lapack routine dgesv: system is exactly singular" | the integer times' results |
| 4 | the same, FD | Panel Summary "Unbalanced" | as exact |
| 4 | a duplicate unit-time pair, one copy an ulp off | the same R error | the coded duplicate message, as exact |
| 5 | computed time-invariant covariate, serial test | the test's cells differ (largest difference 0.0068 on max(1, \|value\|)) | as exact |
| 6 | count rebuilt from a rate: Poisson / ZIP / NB | Notice and PPML / stop / stop | as exact |
| 6 | a count of 0 computed as −5.6e-17 | `dep_negative` | as exact |
| 7 | point bounds 0.1 + 0.2 against 0.3 | R error "missing value where TRUE/FALSE needed" | as exact |
| 7 | upper bound an ulp below the lower | `bounds_order` "lo = 0.3, hi = 0.3" | as exact |
| 8 | one 3 an ulp off: ordered / multinomial | a sixth category / an empty-cell rejection | as exact |
| 10 | share 1 + 1 ulp; 0 as −5.6e-17 | `dep_out_of_range` | as exact |
| 10 | share 1 − 1 ulp; 0 as +5.6e-17 | counted between 0 and 1 (largest cell difference 0.0095 and 0.0034 on max(1, \|value\|)) | as exact |
| 11 | Tobit 0 as −5.6e-17; 15 + 1 ulp | `dep_beyond_limit` | as exact |
| 11 | Tobit 0 as +5.6e-17; 15 − 1 ulp | uncensored (largest cell difference 0.0040 and 0.0059 on max(1, \|value\|)) | as exact |
| 11 | truncated 250 + 1 ulp; +5.6e-17 above 0 | fitted | `dep_beyond_truncation`, as exact |
| 16 | weights unequal in their last bits within units | `weights_vary_within_unit` (45 units) | as exact |
| 17 | a 0 computed as +5.6e-17 under a log (covariate, outcome) | fitted with ln = −37.4 | `log_domain` / `log_domain_outcome`, as exact |
| 18 | bracket code computed as (code × 0.1) × 10 in half the rows | `brackets_mismatch` "8 levels (1, 2, 3, 3, 4, 5, 6, 6)" | as exact |

### 35.7 The tests

- **New:** `helper-computed-data.R` (R10b's comparison, the 81-example enumeration, the cells writer); `test-computed-data.R`, 14 tests, 165 expectations (each tier's rule, one test per row: 4, 5, 6, 7, 8, 10, 11, 11 truncated, 16, 17, 18, and decision 4's helper check); `test-examples-pinned.R`, 1 test, 86 expectations. Each new file ran alone with `test-ascii.R`, 0 warnings (rule 11 from 1.1.0).
  *Note (P1's sixth commit, 2026-12-13, the owner's change to choice 11):* `test-examples-pinned.R` compares the two SHA-256 values on Windows only. On other platforms it compares every numeric cell with `tests/testthat/fixtures/examples_pinned_cells.csv` (its position and kind exactly, its number within a relative 1e-10 with an absolute floor of 1e-10) and the structure lines exactly with `fixtures/examples_pinned_struct.txt` (written as ASCII: a backslash doubled, a character above 0x7F as `\u{<hex>}`; `pinned_escape()` and `pinned_unescape()` in `helper-computed-data.R`). Both fixtures were written from this machine's run with the test's own helpers; on Windows the test also checks them against the two hashes, runs the other platforms' comparison, and checks its tolerance (a cell 5e-11 away passes, one 2e-10 away does not). The file now has 1 test and 94 expectations on Windows (+8); it ran alone with `test-ascii.R`, 101 expectations, 0 failed, 0 warnings (9:14:56 to 9:15:33 AM).
- **Changed:** `helper-syntax-roundtrip.R`'s `syntax_table_diff()` (decision 4); its readers (`test-syntax-roundtrip.R`, `test-manual-examples.R`, `test-legacy-1-1.R` to `-1-3.R`) ran alone and passed.
- **The targeted run** (every test file of the analyses touched, with the new files and `test-ascii.R`): 1,486 tests, 88,298 expectations, 0 failed, 0 errors, 0 warnings, the 4 known skips of `test-ordreg-parity-stata.R`, 21.5 min.
- **The full suite,** once (rule 12), pinned, 16 workers: **1,855 tests, 117,119 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips**, 25.8 min (11:11 to 11:37 PM). Against 1.5.0's 1,840 and 116,868: the 15 tests and 251 expectations of the two new files. It ran on the code and tests of the phase's final commit; only screenshots and records were committed after it, which no test reads. *Note (P1's sixth commit, 2026-12-13):* that commit changes `test-examples-pinned.R` (above), so the suite now has 1,855 tests and 117,127 expectations on Windows, 8 more; by the owner's instruction the file ran alone, not in a second full suite.

### 35.8 The documents

- **Edition 1.5.1:** `rm-edition`; `00refs.yaml` and its generated `R/00jmv.R`; the D5 items of the eleven UI item files; `CITATION.cff`; Appendix D; `shots.yaml`'s version and `install-installed`'s alt text ("version 1.5.1").
- **Decision 6's sentences:** Chapters 6 to 15 and `options/shared.yaml`'s log-outcome slot; `limits.yaml`'s `fracreg-range` no longer says "checked exactly". The wording is in the report's table.
- **The shots:** the render stops unless `shots.yaml`'s version is the edition (MD-11), and the driver unless the installed module's is, so all 135 were retaken in clean mode with the 1.5.1 build in 2.7.41 (12:00 to 1:03 AM): 132 taken, 0 privacy hits, 0 duplicates. Three (`install-menu`, `plotted-values-window`, `formula-transform`) failed the welcome-view guard twice each: jamovi left a `jmv-welcome-panel` unhidden, drawn over the empty pane at x 661.8 to 851.5 but showing nothing; inside each crop the failed takes are pixel-identical to the committed 1.5.0 images, which are kept. Of the 135 raw images, 86 are pixel-identical to 1.5.0's and 49 differ: the References entries' edition, D6b's weights labels in parts of the window outside the crops (shots D6b did not retake), the Installed tab's version, and glyph and icon anti-aliasing (`ols-diagnostics`, 43,699 pixels, visibly identical). Every changed region was opened, old beside new.
- **The renders and checks:** see 35.9.

### 35.9 The builds, the console and the renders

- **Builds** (`jamovi_dev\p1_work\tools\build_install.ps1`): 28.14, 56 entries; 2.7.41, 55 entries; each listing equal as a set and in order to the 1.5.0 gate's; NEWS.md (and in 28.14 README.md) byte-identical to the tree's; only `raidermetrics` under `R/`; no development file; no `temp/`.
- **The console** (session 1, Console, Active, `Default`, LogonUI False from 11:57:39 PM to 1:42:35 AM; `tscon` refused to the session, error 5, and run by the owner): the retake; the References on screen (Linear Regression, the four entries whole, edition 1.5.1; 0 privacy hits); item D5 in all eleven files in 2.7.41 and in 28.14, 3 of 3 checks each; then `release-1.5.0` reinstalled in 2.7.41 from a clone (55 entries, its listing the gate's), `%APPDATA%\jamovi` restored `identical: true` over 1,579 files (`modulesChanged` the six build-stamp files), the settings check passed.
- **Renders:** the preflight's on `dev-1.5` (Part 0, 7.1 min; the 1.5.0 figures); a first P1 render stopped at `rm_shot()`, by design, on `shots.yaml`'s 1.5.0 (above); the final render on P1's content (1:45 to 1:52 AM, 7.0 min): "Output created" four times, veraPDF PDF/UA-1 PASSED for both PDFs, stderr empty; `check_build.mjs` BUILD CHECKS PASSED: 167 images with alt text, 135 shots; 3,858 internal links (1.5.0: 3,857; most likely Appendix D's second entry in its table of contents), 0 broken; 149 site links and 131 guide links; 0 unresolved cross-references; 13 external addresses, 11 below 400 and the 2 waiting for publishing (the validation repository at `release-1.5.1`, 404 until the tag is pushed); 0 axe violations; 203 codes; the word scan 0 hits; CITATION.cff 1.5.1 equal to DESCRIPTION. **The guide 62 pages (unchanged), the Reference Manual 624** (1.5.0: 622; the rules' sentences and Appendix D's new entry). Every "1.5.0" left in the pages and PDFs is historical ("from version 1.5.0 on", Appendix D's 1.5.0 entry); Appendix D reads "Edition 1.5.1. Module version 1.5.1.", with no date until release step 3. *Note (P1's sixth commit, 2026-12-13):* Appendix D's second sentence now reads "Every number is recomputed, and every screenshot retaken or confirmed, with module version 1.5.1." (the owner's correction: three screenshots are 1.5.0's, confirmed). Rendered again with it (9:16 to 9:23 AM, 6.8 min): "Output created" four times, veraPDF PASSED for both PDFs, stderr empty, `check_build.mjs` BUILD CHECKS PASSED, 3,858 internal links, the guide 62 pages and the Reference Manual 624, as before. *Note (release step 3 of 1.5.1, 2026-12-15):* release step 3 set `CITATION.cff`'s `date-released`, so Appendix D now reads "Module version 1.5.1, released 2026-12-15." (Section 35.13).

### 35.10 The gate's instructions (1.5.1)

CLAUDE.md, "Releasing a version", step 2, applies throughout, with standing items (a) to (f), K3, L5, M2, M3, N3 and G3, the standing console handoff (CLAUDE.md, "Standing rules from 1.5.1", rule 1), and PATCH_1_4_1_SPEC.md Section 12 for every step not changed here.

- **The form:** 1.4.1's: 1.2.1's form (the setup, `test_local()` inside the stall check, the full UI suite in 2.7.41 and 28.14), **plus the pipelines whose scripts call the changed estimators,** rerun into the scratch folder and compared byte for byte with the committed outputs (CONVENTIONS 7's classes where a script already has one; 74c as D-5 of IMPROVEMENTS_SPEC.md settles), **plus the manual's render and build checks** (Section 30.10). No Stata, so no serial-number scan.
- **The pipelines** (U3's 21, IMPROVEMENTS_SPEC.md Section 10.2, since `R/terms_engine.R`'s log domain is shared by every estimator; plus 100b; plus 43, which sources 42 with design B, since P1c: Section 35.11): 04, 11, 18, 25, 26, 27, 34, 35, 35b, 42, 43, 49, 54, 55, 61, 67, 73, 74c, 86, 94, 98, 99 and 100b, in three lanes bounded by script 54, 43 after 42 in the lane that runs 42 (U3: 7.43 h of wall time; P1c's census: 7.83 h). Expected: every output byte-identical to the committed outputs, which since P1c's commit 8 hold 42's and 43's regenerated fits, indicators and size files (Section 35.11). *Note (P1c, 2026-12-14):* this line first read "Expected: every output byte-identical (the bundled and validation data hold no value within either tier's tolerance that the release did not already treat alike: Section 35.5)". That held for the bundled and validation data, but not for the outcomes that scripts 42 and 43 simulate inside their replications: the gate's first run stopped at 42 (`jamovi_dev\reports\2026-12-13_1553_gate_1_5_1.md`), and P1c's census found 43 changed the same way (Section 35.11).
- **The commit:** the head of `origin/patch-1.5` after P1c's push, whose full hash the gate's prompt gives. The chat checks that `origin/patch-1.5` points to it and that HEAD equals it. That head is P1c's ninth commit, records only (this file and CLAUDE.md), which cannot name its own hash; its parent is P1c's eighth commit, the regenerated outputs, `56aac34b62e5ebd758e0d9876f8bbaee65193002`, and the chat also checks that parent. *Note (P1c, 2026-12-14):* this line first named the head after P1's push: P1's six commits were pushed on 2026-12-13 with head `b582ff7cf314ca6f373ec8cd34050d7fdaa8948f` (`git ls-remote`), and the line was recorded in a seventh commit, records only, `016d706`, whose parent is `b582ff7`. The gate's first run cloned `016d706` (Section 35.11).
- **The folders:** `gate_1_5_1` (created empty by the owner), `gate_1_5_1_scratch` (with the gate's `status.md`; `RAIDERMETRICS_REF_DIR`), `gate_1_5_1_lib` (`RM_VALIDATION_LIB`). *Note (release step 3 of 1.5.1, 2026-12-15; the owner's W3, item 1):* these are the first run's folders. The second run, which passed, used `gate_1_5_1b`, `gate_1_5_1b_scratch` and `gate_1_5_1b_lib`, with the status prefix `GATE151B` (Section 35.12).
- **The legacy files:** the same 28 (PATCH_1_4_1_SPEC.md Section 12); 1.5.1 saves none. `node run.mjs --dry`: 508 items, 6,171 checks, 115 image checks.
- **Expected:**
  - `test_local()`: 1,855 tests, 117,127 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips (P1's full suite, 117,119, plus the 8 of the sixth commit's `test-examples-pinned.R`, Section 35.7);
  - the `.jmo`: 55 entries in 2.7.41 and 56 in 28.14, each listing equal to the 1.5.0 gate's (Section 32.3) as a set and in order;
  - the UI suite: 508 items and 6,171 checks per series, every one passing, D5.1.2 now expecting edition 1.5.1; 0 "resize_image retry" and 0 "had lost the focus" lines; *note (release step 3 of 1.5.1, 2026-12-15; the owner's W3, item 2):* the new edition changes two checks in each of the eleven item files, D5.1.2 (the guide's entry, and its `before:`, the Reference Manual's) and D5.1.3 (the Reference Manual's entry), not D5.1.2 only, and both gate runs wrote both into their expected differences before any UI run (Section 35.12; CLAUDE.md, "UI suite", "A new edition of the documents");
  - the manual: `render.ps1` with `RM_QUARTO`, `RM_JAVA_HOME` and `RM_MANUAL_LIB` set to `jamovi_dev\tools\`, "Output created" four times, veraPDF PASSED for both PDFs, `check_build.mjs` BUILD CHECKS PASSED, the page counts as P1's (35.9). *Note (release step 3 of 1.5.1, 2026-12-15; the owner's W3, item 3):* the three variables are set in the command that runs `check_build.mjs` as well as in the one that runs `render.ps1`. Outside a clone that sits in `jamovi_dev\`, its defaults (`..\tools`) find nothing: in the second gate run, `check_build.mjs` started without them stopped at its own setup check before any build check ran (Section 35.12, choice 1).
- **Projected time:** about 12 h for 1.2.1's form with the manual (Section 32.5), plus the pipelines' lanes, about 7.5 to 8 h, before the stall check: **about 19.5 to 20.5 h**. *Note (release step 3 of 1.5.1, 2026-12-15; the owner's W4):* the second run took **19 h 44 min**, with the pipelines' lanes 459.4 min (bounded by 54) and the UI suite 301.2 and 303.5 min by `run.log`; about 20 h is the figure to project for a gate of this form (Section 35.12).

### 35.11 The pipeline census (P1c)

The gate's first run (2026-12-13, a fresh clone of `016d706`) stopped in its pipelines at script 42: 3 of its 6 files differed in 850 cells, while its coverage, size and `wald_agree` columns were byte-identical (`jamovi_dev\reports\2026-12-13_1553_gate_1_5_1.md`). The owner chose that report's option A (2026-12-13):
1. keep the two-tier rule;
2. find every committed pipeline output that `016d706` changes;
3. regenerate those outputs on `patch-1.5`, provided every difference is of 42's kind;
4. rerun the gate with no expected differences.

P1c did this in the main clone on 2026-12-13 and 14. Its report is `jamovi_dev\reports\2026-12-14_*_P1c.md`.

**The run.**
- **Where:** the main clone at `016d706`, clean. Every script wrote into `jamovi_dev\p1c_work\` (`RAIDERMETRICS_REF_DIR`), with the main validation library in `RM_VALIDATION_LIB` (all 75 packages at their pins, jmvcore 2.7.35).
- **The tools:** the gate's lane tools, copied outside the repository with only their paths changed. Each step's `Rterm.exe` ran pinned at High priority with affinity 65535, both read back.
- **The comparison:** the gate's `compare.R` compared each output with `validation/output/` at `016d706`, exported with `git archive`. 74c was compared with U3's own CSVs (D-5).
- **The lanes:**
  - lanes 1 to 3 were U3's, from 4:25 PM on 2026-12-13 to 12:15 AM on 2026-12-14 (7.83 h, bounded by 54);
  - lane 4 ran 43, and lane 5 ran `mc_parallel_check.R` (both below).

  No difference stopped a lane.
- **Every step ended ok:**
  - exit status 0 and stderr empty (for 34 and 35b, R's warning summary only: CLAUDE.md, "Common commands");
  - the validation library's namespace check passed, except in 04 and 11, which have none (CLAUDE.md, "Environment", the known gap);
  - 35b's and 100b's inputs were seeded from the committed export, as in the gate;
  - `git status` was clean after each step.

**Rebuilding the list** (the owner, 2026-12-13). Every tracked R script and do-file in `validation/`, outside `output/`, `reference/` and `data/`, was searched by five routes:
- **A:** it loads the package (`load_all`, `library` or `requireNamespace` of raidermetrics, or `raidermetrics::`).
- **B:** it sources the package's `R/` files directly.
- **C:** its code, not its comments, names one of these:
  - a function P1 changed: `countreg_outcome`, `fracreg_outcome`, `limreg_limit_y`, `limreg_bracket_bounds`, `limreg_interval_bounds`, `limreg_diag_design`, `limreg_fit`, `mnreg_outcome`, `outcome_labels_present`, `ordreg_outcome`, `panelreg_diag_design`, `panelreg_diag_serial`, `panelreg_fit`, `panelreg_unit_weights`, `panelreg_plot_context`, `terms_design`, `te_dep_apply`, or `R/tolerance.R`'s helpers;
  - an estimator that reaches one (every `*_fit()` calls `terms_design()`, which holds the log domain);
  - an analysis function.
- **D:** it sources a script with route A or B, directly or through another script.
- **S:** it is a do-file that calls R.

No script has route B, and no do-file calls R.

| Script | Found by | Result |
|---|---|---|
| 04, 11, 18, 25, 26, 27, 34, 35, 35b, 42, 49, 54, 61, 67, 73, 74c, 86, 94, 98, 99, 100b | A and C | in Section 35.10's list; run |
| 55 | A (it loads the package; its code names none of the functions) | in the list; run |
| 43 | D (it sources 42 with design B) | **added to the list** (the owner); run |
| `mc_parallel_check.R` | A | run (the owner); it has no committed output of its own, so it is not added to the list |
| 74, 74b | A and C | they reach the package but have no committed outputs (they need the `RM_CAPTURE_*` variables), so they are outside the census and the gate; not run (the owner) |
| exploration: `dbg293p.R`, `dbg293r.R`, `dbg293sep.R`, `dbg293stata.R`, `i0_r_existence.R`, `i0_r_mc.R` | A | the same as 74 and 74b |
| exploration: `i0_r_intreg.R`, `i3_interval_existence.R`, `margins_table.R`, `t3_truncated_existence.R`, `t3b_truncated_exact.R` | A and C | the same as 74 and 74b |
| 63, 64 (do-files) | C only: Stata's own `intreg` | do not reach the package |
| 75b, 87b | C only: they define their own `ols_fit()` and `ols()` | do not reach the package |
| exploration: `p0_r_names.R` | C only: a name in a string | does not reach the package |
| exploration: `f0_r_part3.R`, `i0_lib.R` | the names appear in comments only | do not reach the package |

**The census.** Conclusion-level cells are every coverage, size, power, rejection-rate or agreement column (the columns matching `cover|size|power|reject|rate|agree|failure`) and every summary, me_check or failures file.

| Script | Lane | Minutes | Files | Result | Conclusion-level |
|---|---|---|---|---|---|
| 04 | 2 | 0.2 | 2 | byte-identical | indicators: `package_covers`, `reference_covers`; summary |
| 11 | 2 | 0.1 | 2 | byte-identical | as 04 |
| 18 | 3 | 6.6 | 3 | byte-identical | indicators: covers, `package_rejected`; summary |
| 25 | 3 | 71.1 | 5 | byte-identical | indicators: covers, `package_rejected`; me_check; summary |
| 26 | 3 | 60.0 | 5 | byte-identical | indicators: covers; tests: `statistic_agrees`; summary |
| 27 | 2 | 0.2 | 1 | byte-identical | none |
| 34 | 2 | 40.2 | 7 | byte-identical | indicators: covers, `package_rejected`; size and size_x4: `agree`; me_check; summary |
| 35 | 2 | 331.6 | 5 | byte-identical | indicators: covers, `package_rejected`; tests: `agree`; summary |
| 35b | 2 | 16.6 | 1 | byte-identical (its seed set aside) | tests: `agree` |
| 42 | 3 | 3.9 | 6 | **3 byte-identical, 3 differ (850 cells)** | fits: `wald_agree`; indicators: covers, `package_rejected`, `agree`; size: `agree`; summary, me_check, failures: **none differs** |
| 43 | 4 | 11.7 | 6 | **3 byte-identical, 3 differ (3,470 cells)** | as 42: **none differs** |
| 49 | 3 | 5.7 | 4 | byte-identical | failures; summary |
| 54 | 1 | 470.0 | 5 | byte-identical | indicators: `agree`; failures; summary |
| 55 | 2 | 71.8 | 1 | byte-identical | `separated_pkg`, `separated_lpsolve`, `agree` |
| 61 | 3 | 2.3 | 4 | byte-identical | failures; summary |
| 67 | 3 | 1.1 | 5 | byte-identical | failures; summary |
| 73 | 3 | 1.6 | 4 | byte-identical | failures; summary |
| 74c | 3 | 1.3 | 3 | byte-identical (against U3's CSVs) | summary |
| 86 | 3 | 1.4 | 3 | byte-identical | failures; summary |
| 94 | 3 | 9.7 | 2 | byte-identical | summary |
| 98 | 3 | 19.1 | 3 | byte-identical | columns: `rejections`, `rate`; guards: `rejections`, `size` |
| 99 | 3 | 206.5 | 6 | byte-identical | failures and summary, ordered and zero-inflated |
| 100b | 3 | 0.03 | 2 | byte-identical (its 3 seeds set aside) | none |
| `mc_parallel_check.R` | 5 | 0.9 | 3 | its own check passed: the indicator files with 1, 3 and 8 workers are byte-identical to each other and to the committed `04_coverage_mc_indicators.csv`; no committed counterpart | indicators: covers |

Of the 85 committed files compared, 79 are byte-identical and 6 differ. Each differing file's cells are below (columns from `compare.R`'s cell lists). "Largest" gives the largest relative and absolute differences among the non-count cells; `n_zero` is a whole-number count.

| File | Cells | Columns (cells) | Largest | SHA-256 at `016d706` | SHA-256 regenerated |
|---|---|---|---|---|---|
| `42_coverage_mc_fractional_fits.csv` | 325 | `n_zero` 185 (+1 ×170, +2 ×10, +4 ×5); `kappa_max` 44; `package_wald` 43; `min_eigen` 40; `min_rel_info` 13 | 3.42e-15 relative; 9.09e-13 absolute | `c1be56b80d953c9813348e15f886168eccba60d8e70d7be9bff80e036a2f7c73` | `69f9d74c7c55d5cc23ac8986a168248140a7dc358cd1746d015103fcf24ba867` |
| `42_coverage_mc_fractional_indicators.csv` | 425 | `package_lower` 234; `package_upper` 191 | 1.43e-14; 6.66e-16 | `80a7a495dbae0c7f0860d403a910e8ea3c1caa0c3a171fc76bf65ca19f05bb02` | `2b0e0064f01d72c91a7b8499b2c01249b21e201491d7b34b012bc1a93ecfc3b1` |
| `42_coverage_mc_fractional_size.csv` | 100 | `package_wald` 100 | 6.51e-15; 7.11e-15 | `91f57b68543e290f04d37f267f335a99cef3050499f3b5c5b795fc5ad9bc71fc` | `d0f539554983a4b1215867624691ba62f37324a67643cd27de3c6b98494e609f` |
| `43_mc_fractional_probit_fits.csv` | 1,118 | `n_zero` 555 (+1 ×470, +2 ×75, +3 ×5, +7 ×5); `package_wald` 175; `kappa_max` 166; `min_eigen` 150; `min_rel_info` 72 | 6.99e-15; 2.27e-12 | `ca7e7a84119bc0b27f4ad5d6f84b9fa4238e69e12894c8ab3f0ed79df3f2b551` | `f8e81c29bac69c68afa79358373c05c293ad3caf22fcd269990ba425271ea551` |
| `43_mc_fractional_probit_indicators.csv` | 1,980 | `package_lower` 1005; `package_upper` 975 | 5.90e-14; 4.44e-16 | `e57a21573a884e39950b797b0dc1572c4054bd765f8e5989794944a2c5ed3cd1` | `b8ca39bee44a38e2f56932a6a4c491aa0db444c7263d2b1006b28720f50df9e0` |
| `43_mc_fractional_probit_size.csv` | 372 | `package_wald` 372 | 4.48e-14; 1.42e-14 | `5217ee0194a683a2cdcd8e6fd2b0d011ff482e0012c0a3976b88a8e0d7a5f236` | `b7f16b44d171b2bcfc453895cdda40c1b665ea7552854e1e9f859629de65cf43` |

- **The cause:** tier 2, R10b's row 10, in `fracreg_outcome()` (Section 35.4).
  - Both scripts draw each share that is not a 0 or 1 from a beta distribution (`qbeta()`). From 1.5.1, a draw within `rm_tol_boundary` of 0 is counted at 0. Here that is 1.42e-14, since the largest |y| is 1 in every replication.
  - In 42, 37 of 500 replications hold such draws, 42 values in all. In 43, 111 replications hold 134. The draws are between 8.1e-26 and 5.8e-15 (42) and between 1.3e-87 and 1.2e-14 (43). The smallest value kept is 1.86e-14 (42) and 1.54e-14 (43). None is near 1.
  - Rebuilt with each script's own simulation code, the number snapped in each replication equals its change in `n_zero` in every replication, in all 5 fits. `n_one` is unchanged.
  - The other cells move because the boundary group changes. In 42 and 43, the cell lists hold no conclusion-level cell and no `iterations`, `n_boundary` or `rank_interior` cell, and the failures files are byte-identical, so no fit failed or converged differently.
- **The decision rule** (the owner): a boundary or whole-number count moved by the snap; numeric cells moving at most 1e-12 relative; no conclusion-level cell changing.
  - **Met by both scripts.** The largest relative difference is 5.90e-14 (43, indicators, `package_lower`).
  - The largest absolute difference is 2.27e-12 (43, fits, `package_wald`, a Wald statistic of 776.19 in both).
- **A finding for the owner:** these draws are genuine values below the tier-2 threshold, not rounding noise. The rule treats them as it states. Section 35.3 says "only rounding noise is snapped", and the Reference Manual's Fractional chapter and `limits.yaml` say a value "that misses 0 or 1 only by rounding error" is treated as 0 or 1. Both describe the rule's purpose, and the chapter states the threshold exactly. Neither was changed in P1c.
- **The readers** (rule 4 from 1.1.0): the six files are read by no script, test or hash list other than their writers. They are named only in historical records (INTERACTIONS_SPEC.md Section 10.13's table, RELEASE_1_0_PLAN.md), which keep their values.
- **Reproducibility:** the census's three 42 files have the same SHA-256 as the gate's first-run rerun, and its cell list for 42 is byte-identical to the gate's.
- **The regenerated files:** P1c's eighth commit, `56aac34b62e5ebd758e0d9876f8bbaee65193002`, holds the census outputs of 42 and 43 unchanged, and only those six files. Nothing under `validation/reference/` changed (hard rule 1). Each committed blob's SHA-256 is the "regenerated" value above. The ninth commit holds these records.

### 35.12 Gate result (release step 2, 2026-12-14 to 2026-12-15)

**PASSED on its second run** (the owner's W1, 2026-12-15), in Section 35.10's form, from a fresh clone of `0083828` (P1c's ninth commit; its parent `56aac34` checked) in `gate_1_5_1b`, with `gate_1_5_1b_scratch` and `gate_1_5_1b_lib` and the status prefix `GATE151B`. It ran from the clone at 9:17 AM on 2026-12-14 to GATE DONE at 5:01 AM on 2026-12-15: **19 h 44 min**. Stata was not used, so there was no serial-number scan. The report is `jamovi_dev\reports\2026-12-15_0504_gate_1_5_1b.md`. The first run (2026-12-13, a clone of `016d706`), which stopped at pipeline 42, and P1c are in Section 35.11. Every UI file passed on its first attempt, nothing stopped the chain, and no tool was edited after the lanes started.

**The parts:**

| Part | Result | Time |
|---|---|---|
| Setup and preflight | the clone, `hold_awake`, `.Rprofile`, `npm ci --no-update-notifier`, the validation library (76 s, 75 packages at their pins, jmvcore 2.7.35); only jamovi 2.7.41.0 and 28.14.0.0 installed; standing item (b): no Creative Cloud or Killer process, the seven services Manual, `\Launch Adobe CCXProcess` and `\Adobe Acrobat Update Task` Disabled, the Acrobat DC helpers recorded, no `AdobeARM.exe`; the settings check; the 28 legacy files equal to PATCH_1_4_1_SPEC.md Section 12's; `uitest/expected.R` alone, 0 source errors; `run.mjs --dry`, 508 items, 6,171 checks and 115 image checks | 16 min (`expected.R` and `--dry` 10.2 min of it) |
| The 23 pipelines, three lanes bounded by 54 | lane 1: 54; lane 2: 35, 35b, 34, 55, 27, 04, 11; lane 3: 99, 25, 26, 98, 94, 49, 42, 43, 18, 61, 74c, 73, 86, 67, 100b. Every step pinned High / 65535 as read back, none of the forbidden variables set, at most two Monte Carlo slots with no wait, exit 0, stderr empty (34 and 35b: R's one-line warning summary only), `git status` clean. **All 85 output files byte-identical** with the committed files at `0083828`, the regenerated 42 and 43 included (74c against U3's CSVs, D-5); the expected differences, written before the run, were none | 459.4 min (lanes 459.4, 449.0 and 385.1 min) |
| The manual | `render.ps1 -OutputDir` the scratch folder (8.1 min, Quarto 1.11.9, veraPDF 1.28.2): "Output created" four times, veraPDF PDF/UA-1 PASSED for both PDFs, stderr empty. `check_build.mjs`: BUILD CHECKS PASSED (167 images with alt text on 53 pages, 135 shots; 3,858 internal links, none broken; 149 site links and 131 guide links; 0 unresolved cross-references; 13 external addresses, 11 below 400 and 2 waiting for publishing; 0 axe violations; 203 codes; the word scan 0 hits; CITATION.cff 1.5.1 equal to DESCRIPTION). The guide **62** pages and the Reference Manual **624**; Appendix D "Edition 1.5.1", then "Module version 1.5.1." with no date | 10 min |
| The console handoff | `tscon 1 /dest:console` refused (error 5), as in P1; the owner ran the line; the console confirmed at 5:37 PM | 14 min (the notice at 5:24 PM) |
| The stall check, 1 h | `test_local()` pinned and parallel: **1,855 tests, 117,127 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips**, stderr only "Starting 16 test processes."; `hold_awake`'s largest gap 6 s | 1 h; `test_local()` 24.8 min |
| UI suite, 2.7.41 | passed whole on the first attempt: 508 items, 6,171 checks, 115 image checks; every file identical to the 1.5.0 gate's run but the edition at D5.1.2 and D5.1.3 (11 of 11) | 301.2 min by `run.log` (307.8 min of wall time) |
| UI suite, 28.14 | passed whole on the first attempt: 508 items, 6,171 checks, 115 image checks; every file identical to the gate's own 2.7.41 run (11 of 11) | 303.5 min by `run.log` (310.7 min of wall time) |
| Builds, reinstall, restore | the two builds below, each listing equal to the 1.5.0 gate's as a set and in order; `NEWS.md` (and in 28.14 `README.md`) byte-identical to the clone's; only `raidermetrics` under `R/`, no development file, no `temp/`; `release-1.5.0` reinstalled from a fresh clone (55 entries); the restore `identical: true` over 1,579 files, `modulesChanged` the six build-stamp files; six settings checks, no `format` key | about 3 min |

**The UI suite, all 22 files:**
- **No NOT RUN** and no rerun; 0 screenshot failures; the runner's restore identical after every file; Node's stderr empty.
- **The References checks** (D5.1.1 to D5.1.3) passed in all 22, D5.1.2 and D5.1.3 expecting edition 1.5.1.
- **Option changes:** 0 unrequested, 0 lost or unanswered; only the known two without a request in each series (ols item 9 step 4, fracreg item 10 step 7).
- **`run.log`:** 0 "resize_image retry" lines, 0 "had lost the focus" lines and 0 page errors.
- **Helper gaps over 2 s:** 4, of 2.63 to 2.68 s: in 2.7.41, truncatedreg's quit after item X3, poissonreg's quit after item X1, and fracreg item 15 after step 1 (the save); in 28.14, ordreg's quit before item V5.
- **Holds over 15 s:** 18, of 33.8 to 54.2 s, every one at a file's end while the runner restored, none during an item. The longest, 54.2 s in 2.7.41 poissonreg, is longer than any in the 1.5.0 gate (38.4 s).
- **The session:** every `monitor.csv` row state 0, Console, `Default`, not locked, LogonUI false. `foreground` named VS Code in every row of 21 files; in 28.14 nbreg it named `PickerHost` in 161 rows (choice 2, below). `hold_awake`: 14,132 rows over the whole gate, all session 1, state 0, `Default`, LogonUI False, the largest gap 6 s.

**The builds and the reference listings (the owner's W3, item 7):**

| Build | SHA-256 | Bytes | Entries | `Built` (UTC) |
|---|---|---|---|---|
| 2.7.41, `raidermetrics_1.5.1.jmo` | `EC127342…` | 4,183,943 | 55 | 2026-12-15 00:38:22 |
| 28.14, `raidermetrics_1.5.1.jmo` | `01875566…` | 4,186,048 | 56 | 2026-12-15 05:47:43 |
| 2.7.41 reinstall of `release-1.5.0` | `0A1AC758…` | 4,178,204 | 55 | 2026-12-15 11:00:14 |

The gate's listings, kept outside the repository in `%USERPROFILE%\Desktop\jamovi_dev\gate_1_5_1b_scratch\ui\`, are byte-identical to the 1.5.0 gate's (Section 32.3), so **the reference listings are unchanged for 1.5.1**:
- `jmo_2.7.41_listing.txt`: 55 lines, SHA-256 `f2a475d6c86a8599db56fe50a50d2751058a3cc39abe47a7037084042af3d282`;
- `jmo_28.14_listing.txt`: 56 lines, SHA-256 `e46685b3ede52935481db7ac859d067c14f38b464ededd53d2018e01f71bcd46`.

Nothing from the gate, its tooling included, is copied into the repository.

**The owner's decisions on the gate (2026-12-15):**
- **W1.** The gate is accepted as PASSED in Section 35.10's form.
- **W2.** The gate's eleven choices are accepted. Three are recorded with their reasons:
  - **Choice 1, `check_build.mjs`'s first start.** It stopped at its own setup check ("axe-core not found"), because `RM_QUARTO`, `RM_JAVA_HOME` and `RM_MANUAL_LIB` were set in the render's command but not in its own, and no build check ran. It was started again at once with the variables set, and passed. Accepted under the tooling-stop rule (M2; CLAUDE.md, "Releasing a version", step 2): no build check had run before the stop, so the second start was their first run; every check passed; the evidence was kept (`check_build_setup_stop.out`).
  - **Choice 2, the foreground window.** A Windows `PickerHost` window held the foreground for 14 minutes, 2:45 to 2:59 AM, in 28.14 nbreg, from item 16 to item X3, before item 17's save dialog. Every check passed, there was no "had lost the focus" line, the session stayed on Console, and no `PickerHost` process was left. Recorded, not a stop.
  - **Choice 10, WmiPrvSE.** It ran near one core through every UI file. This is not new: the 1.5.0 gate's `sampler.csv` (`jamovi_dev\gate_1_5_0_scratch\`) gives a mean of 0.83 core over its whole log and about 0.90 in each UI quarter, and this gate's gives 0.83, and 0.88 to 0.94. The cause is the suite's own monitoring. Recorded only.

  The other eight: (3) the four helper gaps and 18 holds recorded, not stopped for; (4) 74c's base U3's own CSVs; (5) the edition class covering D5.1.2 and D5.1.3; (6) the pipelines' expected-differences file's heading time corrected after the lanes started, its content, "none expected", unchanged; (7) the tools the first run's, changed only in paths, the label and the commit, and 43 after 42 in lane 3; (8) the clone of `release-1.5.0` for the reinstall made in Part 1; (9) the sampler started at 5:23:48 PM, before the console notice; (11) the Acrobat updater left for the owner to re-enable.
- **W3.** The documentation findings:
  1. **The folders:** Section 35.10 names the first run's; the second run's are above (a dated note on 35.10).
  2. **The edition in the UI suite:** a new edition changes D5.1.2 and D5.1.3 in each of the eleven item files, not D5.1.2 only (a dated note on 35.10; CLAUDE.md, "UI suite", "A new edition of the documents").
  3. **`check_build.mjs` needs the render's variables:** `RM_QUARTO`, `RM_JAVA_HOME` and `RM_MANUAL_LIB` are set in the command that runs it as well as in the one that runs `render.ps1` (a dated note on 35.10; CLAUDE.md, "Releasing a version", step 2).
  4. **The foreground window:** a window other than Code or jamovi in `foreground` is recorded and reported with its rows and times, not a stop by itself (CLAUDE.md, "UI suite").
  5. **WmiPrvSE:** W2's comparison, recorded above. No action.
  6. **`check_build.mjs`'s external-link list** still marks `https://github.com/DJLacombeTTU/raidermetrics/releases` as "expected until publishing", though it answers 200. The script is in `manual/`, so the change waits for the next development branch, where it is an open item (CLAUDE.md, "Version 1.5.1"). The script is unchanged.
  7. **The reference listings,** unchanged for 1.5.1 (above).
- **W4.** The times, below.
- **W5.** `CITATION.cff`'s `date-released` is set to the tag's date (Section 35.13).
- **W6.** `jamovi/0000.yaml`'s date stays `2026-12-12`. It is the module's date, set at release step 1 (P1), as at every release, and a change under `jamovi/` after the gate would need the gate again. **R10a's F1** ("`jamovi/0000.yaml` has `date: '2026-12-08'` … not the release date"; `jamovi_dev\reports\2026-12-12_2020_R10a.md`) **is closed:** accepted, as release step 3 of 1.5.0 accepted the same for 1.5.0 (its option (a), Section 33).
- **W7.** Zenodo: no change in this step. The owner switches the package repository on in Zenodo before 1.5.1's Release is published, so that 1.5.1's Release gets the first DOI. The documents' DOI passage (`manual/fragments/cite-doi.qmd`) and `CITATION.cff`'s `message` then stay accurate (CLAUDE.md, "Version 1.5.1", the order of the work).

**The times (W4),** beside Section 35.10's projection of 19.5 to 20.5 h:

| Part | Time |
|---|---|
| Setup and preflight | 16 min (`expected.R` and `--dry` 10.2 min) |
| Pipelines, three lanes | 459.4 min, bounded by 54 (lanes 459.4, 449.0 and 385.1 min) |
| The documents | 10 min |
| Console handoff | 14 min (the notice at 5:24 PM, confirmed at 5:37 PM) |
| Stall check | 1 h, `test_local()` 24.8 min |
| UI suite, 2.7.41 | 301.2 min by `run.log` (307.8 min of wall time) |
| UI suite, 28.14 | 303.5 min by `run.log` (310.7 min of wall time) |
| Builds, reinstall, restore | about 3 min |
| **In all** | **19 h 44 min** |

About 20 h is the figure to project for a gate of this form: 1.2.1's form, plus the U3 pipelines in three lanes and the documents.

### 35.13 Release step 3 result (2026-12-15)

- **The commit,** one on `patch-1.5`, "1.5.1: release step 3 (gate recorded, documentation, CITATION date)":
  - this file: the status line; Section 35.12 and this section; dated notes in Sections 35.9 and 35.10 (the second run's folders, D5.1.2 and D5.1.3, `check_build.mjs`'s variables, the actual times);
  - CLAUDE.md: the opening paragraph's 1.5.1 sentence; "Releasing a version", step 1 (the README's validation link), step 2 (the render's variables for `check_build.mjs`, `test_local()`'s gate time, the UI suite's counts and the edition, a dated note on the 1.5.1 gate) and step 4 (the 28.14 build after a shipped Markdown change); "Version 1.5.1" (released, the counts, the README's link, the open item, the order of the work after 1.5.1); "UI suite" (a new edition of the documents; the foreground window);
  - REVIEWERS.md: its present-tense counts, 1,855 tests with 117,127 expectations (508 items with 6,171 checks unchanged);
  - `CITATION.cff`: `date-released: "2026-12-15"` (W5), one line after `version: 1.5.1`, quoted as at 1.5.0; the CFF 1.2.0 schema check gives `valid`, and R's `yaml::read_yaml()` reads it as the string `"2026-12-15"`;
  - **`README.md`:** its link to the validation repository changed from `tree/release-1.5.0` to `tree/release-1.5.1` (the owner's decision, 2026-12-15, after this step's first stop): D-6 (a) pins that link to the release's tag at release step 1, and P1 left it at 1.5.0. One byte differs. No test, render or check reads `README.md`.
- **Unchanged:** NEWS.md; `manual/` and every plan file. Nothing in `R/`, `jamovi/`, `inst/`, `data/`, `tests/`, `uitest/`, `validation/` or `DESCRIPTION`, `jamovi/0000.yaml` included (W6), and no reference or output.
- **The render,** of the whole site and both PDFs, from this step's working tree, with `RM_QUARTO`, `RM_JAVA_HOME` and `RM_MANUAL_LIB` set in the render's command and again in `check_build.mjs`'s (12:36 to 12:44 PM): "Output created" four times, veraPDF PDF/UA-1 PASSED for each PDF, stderr empty; `check_build.mjs` BUILD CHECKS PASSED with the gate's figures (167 images with alt text, 135 shots; 3,858 internal links, 0 broken; 149 site links and 131 guide links; 0 unresolved cross-references; 13 external addresses, 11 below 400 and the same 2 listed as waiting for publishing; 0 axe violations; 203 codes; 0 hits in the word scan; CITATION.cff 1.5.1 equal to DESCRIPTION). The guide **62** pages and the Reference Manual **624**, as at the gate.
  - **Appendix D** reads "Edition 1.5.1", then **"Module version 1.5.1, released 2026-12-15."**, on the web (`reference/chapters/d-changes.html`) and in the PDF.
  - **`2026-12-15`** is printed there only, in neither document's other pages or PDF text. The web pages' `dcterms.date` tags (Quarto's `date: last-modified`) read 2026-12-12 and 2026-12-13, the newest source file's dates, not a release date.
- **Both of the Release's `.jmo` files come from this step** (the owner, 2026-12-15): because `README.md`, which the 28.14 build ships, changed after the gate, the 28.14 `.jmo` is built from `main` here as well as the 2.7.41 one, and the Release uses both in place of the gate's 28.14 build (CLAUDE.md, "Releasing a version", step 4's note). Each is checked against the gate's build of its series: the same entries in the same order, and bytes equal except the build-stamp classes and, in 28.14, `README.md`'s one word. Their copies for Publishing are `jamovi_dev\rs3_151_work\jmo\raidermetrics_1.5.1_jamovi-2.7.41_windows.jmo` and `raidermetrics_1.5.1_jamovi-28.14_windows.jmo`.
- **The full suite,** once, on the step's final content (the Markdown and `CITATION.cff`, none of which a test reads), 12:46:11 to 1:12:01 PM (25.8 min), pinned (`Rterm.exe` at High, affinity 65535; each of the 16 workers read back High / 65535), `TESTTHAT_CPUS=16`: **1,855 tests, 117,127 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips** (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`); stderr held only "Starting 16 test processes."; the working tree's status the same before and after. Only this paragraph was written after the run.
- **After the commit:** `main` is fast-forwarded to `patch-1.5` and tagged `release-1.5.1` (annotated). Both builds are built from `main` and installed, the 28.14 build first and `main`'s 2.7.41 build last, so that it is the installed one (step 3), with `%APPDATA%\jamovi` snapshotted before the first install and restored identical after the second. `main` is then merged into `dev-1.5` ("Merge 1.5.1 into dev-1.5"), the ordinary merge the owner approved (standing rule 7). The hashes, the build records, the merge and the pushes are in the release step's report (`jamovi_dev\reports\`).
