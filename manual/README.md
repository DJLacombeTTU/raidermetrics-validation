# The raidermetrics Quick Start Guide and Reference Manual: sources

A Quarto project of two documents, each web and PDF, planned in `MANUAL_SPEC.md` at the repository root: the raidermetrics Quick Start Guide, the main document for users (MD-23, MD-24), and the raidermetrics Reference Manual, for the details, both written from the same sources. Development only: `.Rbuildignore` keeps this folder out of the package, and `R CMD INSTALL` does not install it, so it never ships in the `.jmo`.

## Building

Once per machine (or per clone, with `RM_MANUAL_LIB` set to a new folder), from the repository root:

1. Quarto **1.11.9** in `..\tools\quarto-1.11.9` (the Windows zip from the quarto-cli releases on GitHub), or named by `RM_QUARTO`.
2. A Java runtime (8 to 21) in `..\tools\temurin-jre-21`, or named by `RM_JAVA_HOME`, then `quarto install verapdf` with that Java on the path.
3. The R library: `& "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" manual/00_setup_manual_lib.R`.

Then render: `powershell -NoProfile -ExecutionPolicy Bypass -File manual\render.ps1` (`-To html` or `-To typst` for one format, `-Doc manual` or `-Doc quick` for one document). The site goes to `manual\_book\`: the guide's web book at its root, the Reference Manual's under `reference\` (rendered first into `manual\_reference\` and copied), a redirect from the old `quick\` address to the root, and the two PDFs, `raidermetrics_quick_start_guide.pdf` and `raidermetrics_reference_manual.pdf`. The guide's links to the manual are numbered from the manual's web book, so the manual's is rendered first.

Then check the rendered books: `& "%USERPROFILE%\Desktop\jamovi_dev\tools\node\node.exe" manual\tools\check_build.mjs` (MANUAL_SPEC.md Section 5, item 5, for both documents: alt text, internal and external links, the links to the manual's site against this build, the guide's links to the manual and their numbers, unresolved references, veraPDF PDF/UA-1 for both PDFs, axe, the messages' explanations and fixes, the one-appendix word scan, with no exception in the guide, and the citation's version). It needs Chrome and the UI suite's `npm ci` in `uitest/`, and ends with "BUILD CHECKS PASSED" only when every check passed.

## What is here

| Path | What it is |
|---|---|
| `_quarto.yml` | the settings both documents share: formats, the pinned Quarto version, the edition (`rm-edition`); the default profile is the Reference Manual's |
| `_quarto-manual.yml`, `_quarto-pdf.yml` | the Reference Manual's web book (its chapter list) and its PDF |
| `_quarto-quick.yml`, `_quarto-quickpdf.yml` | the Quick Start Guide's web book and its PDF |
| `index.reference.qmd`, `chapters/` | the Reference Manual's Preface, chapters and appendices |
| `index.qmd`, `quick/` | the guide's home page (the site's root) and chapters; `quick/guide.yaml` names the shots, the shots to come and the messages it uses |
| `fragments/` | the passages both documents print, each written once (its README lists them) |
| `_brand.yml` | colors and fonts, for both formats |
| `styles/` | the web book's SCSS; the PDF's Typst header and body rules |
| `filters/` | Lua filters: alt text for equations and the marker list's discs (PDF), and the guide's links to the manual (`manual-links.lua`) |
| `R/` | the helpers: `setup.R` (library and edition checks, the package from this checkout, the bundled data), `format.R` (numbers and tables as jamovi shows them), `markers.R` (annotated screenshots), `guide.R` (the guide: which document, its links to the manual, its pages), `limits.R` (the limitations and what is out of scope) |
| `examples/` | each worked example's call, written once |
| `quickstart.yaml` | every analysis's quick start, printed by the manual and the guide |
| `limits.yaml` | the limitations and what is out of scope, written once (MD-24): the Reference Manual's Limitations sections and Chapter 3, and the guide's page on limits (`R/limits.R`) |
| `mc_studies.yaml`, `datasets.yaml` | the words of Appendix B's sentence on each Monte Carlo study and of Appendix E's description of each bundled data set; every number they print is read at build time from the validation's files, the data and the simulation scripts (MD-24) |
| `shots.yaml`, `shots.schema.json` | the screenshot list and its schema |
| `images/raw/` | the untouched screenshots and their element boxes |
| `messages/` | the messages catalog: the generator, its generated data, and the hand-written explanations (with the guide's one-line fixes) |
| `fonts/` | Noto Sans, Noto Sans Mono and Noto Sans Math, with their SIL Open Font License |
| `00_setup_manual_lib.R`, `r_manual_packages.csv` | the pinned R library |
| `render.ps1` | the build |
| `tools/` | `options_map.R` (the coverage of options, tables and plots) and `check_build.mjs` (the build checks) |
