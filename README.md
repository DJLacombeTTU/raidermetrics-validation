# raidermetrics

Applied econometrics for [jamovi](https://www.jamovi.org): eleven analyses under an **Econometrics** menu (linear regression with robust and cluster-robust standard errors; binary, ordered, multinomial and fractional regression; Poisson and negative binomial regression with optional zero inflation; Tobit, truncated and interval regression; and linear panel regression), validated against Stata 19 and against independent R implementations, with marginal effects, margins, diagnostic tests and plots. Written for PhD econometrics courses at Texas Tech University.

## Installation

Requires jamovi 2.7.41 or later (solid series).

- **From the jamovi library** (once the module is listed): in jamovi, **Modules > jamovi library**, then **raidermetrics**.
- **Side-loading a `.jmo` file (Windows):** download the file for your jamovi series from this repository's [Releases page](https://github.com/DJLacombeTTU/raidermetrics/releases) (a `.jmo` works only on the operating system and the jamovi series it was built for), then in jamovi choose **Modules > jamovi library > Sideload** and select the file.
- **In R:** `install.packages("remotes")`, then `remotes::install_github("DJLacombeTTU/raidermetrics")`. It also updates the packages the module depends on, `jmvcore` among them, to their current versions (in an interactive session it asks first). The module runs with jamovi's own `jmvcore`, so this does not affect jamovi; to keep an R library's packages as they are, add `upgrade = "never"`. Every analysis runs in R from the code jamovi's syntax mode shows.

## Documentation

Start with the raidermetrics Quick Start Guide, at <https://djlacombettu.github.io/raidermetrics/>. The raidermetrics Reference Manual, at <https://djlacombettu.github.io/raidermetrics/reference/>, is for the details. The PDFs of both are attached to each release. The changes in each version are in [NEWS.md](NEWS.md).

## How it was validated

Every result was checked against Stata 19 and against an independent R implementation, under one decision rule fixed in advance. The scripts, the reference values, the test suite, the click-through suite and the design records are in [raidermetrics-validation](https://github.com/DJLacombeTTU/raidermetrics-validation/tree/release-1.5.0), at the tag of each release.

raidermetrics is implemented in R from the published econometric literature cited in its specifications. It contains no code copied or translated from Stata or from user-written Stata commands. Stata was used to compute reference results for validation; where a specification records that a Stata file was read, it was read to establish what Stata computes, and the module's code was written from the published method. Two diagnostic functions that had followed Stata's code, and the README's R examples that repeated them, were rewritten from the published methods in 1.4.1. Shapiro–Wilk above 5,000 observations follows R's own implementation (`swilk.c`, the R Core Team, GPL-2 or later), with attribution.

## License and contact

Copyright (C) 2026 Donald Lacombe.

GPL (>= 2); see [LICENSE](LICENSE). Donald Lacombe, Texas Tech University, [donald.lacombe@ttu.edu](mailto:donald.lacombe@ttu.edu). To report a problem, open an issue in this repository's [issue tracker](https://github.com/DJLacombeTTU/raidermetrics/issues).

Stata is a registered trademark of StataCorp LLC. raidermetrics is independent of, and not affiliated with, sponsored by or endorsed by StataCorp.
