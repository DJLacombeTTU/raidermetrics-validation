# fragments/: passages that the Reference Manual and the Quick Start Guide both print

Each file here is a passage of the raidermetrics Reference Manual that the raidermetrics Quick Start Guide (MANUAL_SPEC.md, MD-23) prints too, written once (D5d). The manual's chapter includes it where the passage stood, with `{{< include /fragments/<name>.qmd >}}`, and so does the guide, so a change is made here and reaches both. The files hold no heading and no comment line (pandoc would pass an HTML comment into the web page), and a passage that names its own document prints `rm_doc_noun()` (`R/guide.R`), "manual" or "guide". A passage's cross-references (`@sec-...`) name sections that the guide has too, under the same id, or the manual's, which the guide turns into links to the Reference Manual's pages under the site's `reference/` (`filters/manual-links.lua`; MD-24).

Moving the passages here left the manual's rendered pages byte-identical (D5d; MANUAL_SPEC.md Section 27).

| Fragment | From the manual's | Used by the guide's |
|---|---|---|
| `install-requirements.qmd`, `install-library.qmd`, `install-sideload.qmd`, `install-installed.qmd`, `install-update.qmd` | Chapter 1 | Installing |
| `first-setup.qmd` (the setup chunk), `first-open.qmd`, `first-data.qmd`, `first-types.qmd`, `first-types-why.qmd`, `first-run.qmd`, `first-coefs.qmd` (the Coefficients table, its reading and its check), `first-footnotes.qmd`, `first-save.qmd` | Chapter 2 | Your first analysis |
| `how-panel.qmd`, `how-boxes.qmd`, `how-se-kinds.qmd`, `how-se-warning.qmd`, `how-missing.qmd`, `how-factors.qmd` | Chapter 3 | How every analysis works |
| `how-messages.qmd` | Chapter 3 | Your first analysis |
| `how-se-change.qmd`, `how-weights.qmd`, `how-weights-jamovi.qmd` | Chapter 3 | Common tasks |
| `terms-interaction-howto.qmd`, `terms-square-howto.qmd`, `terms-power-box.qmd` | Chapter 15 | Common tasks |
| `plots-margins-intro.qmd`, `plots-margins-reading.qmd` | Chapter 19 | Common tasks |
| `saving-intro.qmd`, `saving-columns.qmd` | Chapter 20 | Common tasks |
| `syntax-mode-on.qmd`, `syntax-mode-copy.qmd` | Chapter 22 | Common tasks |
| `cite-setup.qmd` (the setup chunk), `cite-intro.qmd`, `cite-module.qmd`, `cite-doi.qmd` | Appendix A | How to cite, and the license |
| `license-body.qmd` | License | How to cite, and the license |
