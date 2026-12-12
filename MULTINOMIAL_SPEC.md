# MULTINOMIAL_SPEC.md: Multinomial Regression (Logit/Probit)

The fourth analysis in the `raidermetrics` module, for version 0.5. It gives students the multinomial logit and the multinomial probit with independent errors, with the standard-error choices, probability weights, relative risk ratios, marginal effects and the two tests that Stata's `mlogit`, `mprobit`, `margins`, `test`, `lrtest` and SPost13's `mlogtest` provide. jamovi's built-in multinomial logistic regression has the logit fit with model-based SEs and likelihood-ratio tests of each predictor, and none of the rest (Section 1, "Relation to jamovi's Multinomial Logistic Regression").

Status: **approved by the owner on 2026-10-30 (Phases M0 and M1),** with the decisions MD1 to MD7 recorded in Section 0. Phases M2 and M3 are done (2026-10-30 and 2026-10-31); M3p (the probit) is done. M4 Stage A was approved on 2026-10-31, and Stage B (the jamovi layer) was built. M5 is done (2026-10-31, Section 7), and M6 passed (2026-10-31 to 2026-11-01, Section 4). M7 was not released on its own: 0.5.0's README and NEWS shipped with 0.6.0 (FRACTIONAL_SPEC Section 6, F7). The library submission moved to RELEASE_1_0_PLAN.md, R9 (2026-11-12). Where this text and Section 3's M4 decisions differ (the `categories_alphabetical` Notice, the draft wordings, the shared-code guard), the M4 decisions hold; each such passage is marked below.

Every Stata behavior cited here comes from `validation/28_stata_multinomial_behavior.do` (exploratory; log in `validation/output/28_stata_multinomial_behavior.log`), run in Stata 19 SE on 2026-10-30 in batch mode. The do-file draws a four-category nominal outcome `y4` (Car, Bus, Train, Walk; 788, 480, 401 and 331 rows, 39.4/24.0/20.1/16.6 percent) from a multinomial logit on the x1, x2 and f1 of `sim_ols_pw.dta`, with the binary Monte Carlo's cluster copula. Findings are cited by their letter, for example (M0 b).

The user-written command, with the version line and path the log records from `which`:
- **mlogtest:** SPost13's, "version 3.5.0 2016-10-25 | long freese", read from `jamovi_dev\tools\stata_ado\m\mlogtest.ado`.

**SPost13 in the tools folder** (new in M0). Script 28 found no `mlogtest` in the tools folder and installed SPost13 there (`net set ado` to the tools folder, then the route in ORDINAL_SPEC's header, which resolves to https://spost.su.domains; the tools folder's `stata.trk` records "spost13_ado", distribution date 19Jul2020, installed 30 Oct 2026). Nothing was installed into Stata's own folders. Two consequences:
- **For the ordered analysis's scripts:** `brant` is now read from the tools folder, which is first on their ado-path, rather than from the owner's PLUS. The files are byte-identical to the hashes in ORDINAL_SPEC's header (`brant.ado` 85c707ca…, `_rm_modelinfo2.ado` 56a27b01…, `_rm_rhsnames.ado` cccba562…, `_rm_matrix_noomitted.ado` 8030eba7…), so scripts 19 to 22 load the same code. ORDINAL_SPEC's sentence "The tools folder holds no `brant`" was then out of date; it was corrected at the 2026-11-02 rerun, and do-file 19's header on 2026-11-03.
- **Since 2026-11-03 SPost13 is installed by the documented setup** (ORDINAL_SPEC's header, "Installing the commands on a new machine"), not by script 28, which now stops (`r(601)`) if `mlogtest` is missing from the tools folder: no pipeline depends on another pipeline's installs.
- **The hashes** (SHA-256) of the files `mlogtest` loads: `m/mlogtest.ado` `f03b7af2a35c9f5595d9d346b01ca27269d0974d9a4143ff1fecb6b48d948ac8` (equal to the owner's PLUS copy) and `_/_rm_modelinfo2.ado` (above). `mlogtest, smhsiao` and `hausman` call Stata's own `hausman` and `suest`.

The R evidence comes from scratch scripts written in `jamovi_dev\m0_work`, run in R 4.5.3 from the repository root, and kept in `validation/exploration/` since R4 of 1.0.0 (R0-D15; their outputs and scratch library stay outside):
- `m0_gap.R`, `m0_gap2.R`, `m0_gap3.R` (part 1, jmv's analysis);
- `m0_r_logit.R` (part 3, the logit), `m0_r_probit.R` (part 3, the probit reference prototype), `m0_r_edge.R` (parts 3 and 4, the edge cases and the separation rule), `m0_cran_probit.R` (the CRAN search);
- **Packages:** nnet 7.3-20 (R's own library); VGAM 1.1-14, sandwich 3.1-3, marginaleffects 1.0.0, numDeriv 2016.8-1.1 and haven 2.5.5 from the validation library; mlogit 2.0.0, dfidx 0.2.0, MNP 3.1-6 and bayesm 3.1-7 installed into a scratch library (`jamovi_dev\m0_work\rlib`) only. jmvcore stays 2.7.35 in the main library.

---

## 0. Decisions

### The owner's decisions (fixed)

1. **Scope:** one analysis with two links. Logit is the multinomial logit. Probit is the multinomial probit with independent standard normal errors, the model Stata's `mprobit` fits. Both offer model-based (OIM), robust and clustered SEs; probability weights; relative risk ratios (logit only); average marginal effects on each outcome's probability; marginal effects at the means; predictive margins by factor level; fit statistics; and two tests, (a) that all of a predictor's coefficients are zero across every equation, and (b) that two outcomes can be combined (their coefficients, apart from the intercepts, are equal). Both tests are likelihood ratio under model-based SEs without weights, and Wald otherwise (CONVENTIONS 3).
2. **No IIA tests** (no Hausman, Small-Hsiao or suest-based test). Cheng and Long (2007, *Sociological Methods & Research* 35(4), 583–600, doi:10.1177/0049124106292361) conclude: "tests of the IIA assumption that are based on the estimation of a restricted choice set are unsatisfactory for applied work." The README says the same.
   - **What M0 saw, for the documentation only** (M0 g): on `y4`, drawn from a multinomial logit, so that IIA holds, `mlogtest, iia` rejects at the 5% level for Walk by the Hausman–McFadden test ($\chi^2(10) = 24.40$, $p = 0.0066$) and the suest-based test (18.96, $p = 0.041$), but not by Small–Hsiao ($p = 0.195$). For Bus the Hausman statistic is 0.509 ($p = 0.99999$). The rows are clustered, which all three tests ignore, so this one dataset shows inconsistency between the tests, not their size.
3. **The base outcome** is the first level present in the estimation sample, as in R, with an option to choose another (CONVENTIONS 4). Stata's default is the most frequent outcome (M0 a), so this departs from Stata and agrees with `nnet::multinom` (Section 2).
4. **The multinomial probit with correlated errors is excluded.** Stata's own manual explains why ([CM] cmmprobit, Remarks and examples, "Introduction"): with no alternative-specific variables the covariance parameters are not identified, so such a model converges only when the errors are restricted to be independent and homoskedastic, and the manual recommends `mprobit`, which is designed for models with case-specific variables only. *Note (Q0 of 1.4.1, 2026-12-05): this sentence paraphrases the manual, which it had quoted until 1.4.1 (the copying audit, D6).* A possible future choice-model analysis, with alternative-specific variables and long-format data, could offer it.
5. **The probit is built only after the logit passes every test and its Monte Carlo** (phases M3 and M3p), so one link's problems never block the other's validation, as with the generalized ordered model.

### The recommendations, with the M0 evidence

| # | Recommendation | M0 evidence | Status |
|---|---|---|---|
| 6 | One analysis, `mnreg`, menu title "Multinomial Regression (Logit/Probit)", estimator `mnreg_fit()`, under Econometrics | One likelihood framework (Section 1) serves both links; the tables, tests and data rules are the same for both. jmv's analysis is "Regression > Logistic Regression > N Outcomes" (logit only), so the name does not collide | Kept |
| 7 | Defaults as in the binary and ordered analyses: logit, model-based SEs from the observed information, $z$ inference, R conventions first | Stata's OIM variance is the inverse observed information: Mata's analytic $H^{-1}$ reproduces e(V) within $6.9 \times 10^{-18}$ (M0 a). $z$ under every vce (M0 c). For the logit the observed and expected information coincide (`vglm`'s expected-information SEs are within $1.2 \times 10^{-13}$ of the inverse observed information); for the probit they differ, and the integrate() reference's observed information reproduces `mprobit`'s SEs within $6.4 \times 10^{-11}$ (Section 2) | Kept |
| 8 | Outcome: a factor (Nominal or Ordinal) or a numeric variable with 3 or more distinct values; levels by the O4 rule, with `categories_by_code` and `categories_alphabetical` reused (*superseded at M4: no `categories_alphabetical` in mnreg, Section 3, "M4 design decisions", 5*); two categories rejected with a pointer to Binary Regression; a category limit proposed with evidence | Stata orders numeric codes by value and ignores their spacing and sign: e(b) for codes $y/2 + 0.25$, $y^2$ and $y - 3$ is identical to codes 1 to 4 (mreldif 0), with equations named by value (M0 a); `multinom` the same (rel 0). Stata fits two categories as `logit` (M0 h). **The limit:** `mlogit` fits 25, 50, 51, 60 and 120 categories (120 in 3.7 s; M0 a); `mprobit.ado` refuses more than 30 outcomes (error 149); `multinom` stops at 170 categories with 5 design columns ("too many (1020) weights"); the model has $(J - 1)k$ coefficients, 145 at $J = 30$, $k = 5$ | Kept, with **MD1** (the limits) |
| 9 | The base outcome: binreg's event-level design, a `Level` option with `allowNone`, written as `NULL` by `.sourcifyOption` | binreg's `eventLevel` already does this in both series (UI suite, binreg items). As there, a Continuous (numeric) outcome has no levels in the box, so its base is the default, the smallest value; to choose another, set the variable to Nominal or Ordinal. Stata's `baseoutcome()` names a value, and a value that is not an outcome is an error ("basecategory not found", r(111); M0 a); the module instead falls back to the default with an INFO Notice, as binreg does for a stale event level | Kept |
| 10 | Logit $P(y = j) = \exp(x'b_j)/\sum_k \exp(x'b_k)$, $b_\text{base} = 0$; probit $U_j = x'b_j + e_j$, $e_j$ independent $N(0, 1)$, $b_\text{base} = 0$; document both of Stata's normalizations and recommend one | The logit formula reproduces Stata's $\ell$ within $2.3 \times 10^{-15}$ and its score sum is $4.5 \times 10^{-7}$ at Stata's (default-tolerance) estimate (M0 a). The probit formula, by `integrate()`, reproduces `mprobit`'s $\ell$ within $9 \times 10^{-16}$ at 30 or more points (Section 2). Same signs: all 15 coefficients of `mprobit` have `mlogit`'s sign, the logit's about 1.38 times larger (median ratio; M0 j). **The normalizations:** `probitparam` coefficients are the default's times $1/\sqrt2$ (0.707106781187 for every coefficient), with equal log likelihoods (M0 j). **Recommended: the default** (each error's variance 1), the model decision 1 names and `mprobit`'s default. **But Stata's `probitparam` SEs are not those of the reparameterization:** they are $2^{-1/4}$ (0.8408964) times the default SEs instead of $2^{-1/2}$, for every coefficient, so its $z$ statistics are 0.841 times the default's for the same hypothesis. The default SEs agree with the integrate() reference within $6.4 \times 10^{-11}$, so it is `probitparam`'s that are off (MD5) | Kept (default normalization), with **MD5** (documenting `probitparam`) |
| 11 | The probit likelihood by deterministic one-dimensional quadrature, with an error in the log likelihood below $10^{-12}$ relative on the bundled data, measured in M0 | **Plain Gauss–Hermite** against `integrate()` (rel.tol $10^{-12}$) at the MLE on script 28's data, every row and outcome: $\ell$ error $3.4 \times 10^{-6}$ (10 nodes), $4.0 \times 10^{-7}$ (15), $2.0 \times 10^{-8}$ (20), $4.5 \times 10^{-12}$ (30), $9.0 \times 10^{-14}$ (40), $5.1 \times 10^{-15}$ (60); so 40 nodes meet the target on these data (smallest probability $5.7 \times 10^{-4}$). **But on small probabilities plain Gauss–Hermite fails:** for differences giving $P$ down to $2.6 \times 10^{-19}$ the error in $\ln P$ is $1.2 \times 10^{-7}$ at 40 nodes, and for $P$ down to $2 \times 10^{-57}$ it is 1.6 at 60 nodes and 1.1 at 200. **Adaptive Gauss–Hermite** (nodes centred at the integrand's mode and scaled by its curvature) is within $3 \times 10^{-14}$ in $\ln P$ in every case at 40 nodes (`m0_r_gh_stress.R`). Small probabilities are what the separation rule's C1 and the scores of badly fitted rows depend on | **OWNER DECISION MD3**: adaptive Gauss–Hermite, 40 nodes |
| 12 | Tables: coefficients by equation with an Outcome column naming each non-base outcome; one marginal-effects table with an Outcome column, each predictor's effects summing to zero across outcomes; relative risk ratios as $\exp(b)$, logit only | `margins, dydx(*)` covers every outcome by default and the sums are below $10^{-16}$ for `mlogit` (M0 e), $5 \times 10^{-11}$ for `mprobit` (numerical derivatives in `margins`; M0 j). `mlogit, rrr` exponentiates the intercepts too, with "Note: _cons estimates baseline relative risk for each outcome." (M0 a) | Kept; the intercept row of the relative risk ratios is the baseline relative risk, as the binary analysis's baseline odds |
| 13 | Version 0.5.0 | | Kept |

### The owner's decisions on M0 and M1 (2026-10-30)

The owner approved M1 with these decisions; each keeps the M0 evidence that supports it.

- **MD1. The number of categories** (recommendation 8). **Decided:** more than 10 categories among the rows used: fitted, with the WARNING `dep_many_categories`; more than 30: rejected (`dep_too_many_categories`), for both links. **Reason:** the evidence below.
  - **Why 30:** `mprobit` refuses more than 30 outcomes; with 30 categories and 5 design columns the Coefficients table already has 145 rows and every effects table 120 per term. A Continuous variable put in the outcome box by mistake would otherwise be fitted with one equation per distinct value.
  - **Why 10:** a nominal outcome rarely has more than about ten categories in teaching data; beyond that the warning asks whether the variable is a measurement. (The ordered analysis warns above 20 and rejects above 100, where each extra category costs one threshold, not $k$ coefficients.)
  - **A departure from Stata's `mlogit` and from R** (CONVENTIONS 2.3), recorded in "Conventions and exceptions".
- **MD2. A factor level with an empty outcome cell** (Section 1, "Perfect prediction and nonexistence"). The theory and every M0 case agree that an empty cell in a factor's level-by-outcome table makes the MLE fail to exist, for both links. **Decided as proposed:**
  - a level whose rows are **all one outcome** is omitted with its rows (WARNING `level_predicts_outcome`), as the binary and ordered analyses omit a level that predicts perfectly; Stata's `mlogit` on f_one reports converged = 1 with an SE of 1,853 and "6 observations completely determined", and at 1e-14 a coefficient of 507 with e(V) of rank 15 of 28;
  - a level with **rows in two or more outcomes but none in some outcome** is **rejected** (`level_outcome_empty`). The rejection names the factor, the level and the empty outcome or outcomes, and suggests merging levels or outcomes. **Reason:** its rows are not perfectly predicted, so omitting them would drop real information silently, and merging is the user's choice of what to combine. Stata on f_never: converged = 1, no message, and at 1e-14 an SE of 11.9 million with e(V) of rank 1 of 28;
  - **not taken:** omitting the level and its rows in both cases, which would keep the analysis running in small samples at the cost of discarding observations without the user's choice.
- **MD3. The probit quadrature** (recommendation 11, changed). **Decided:** adaptive Gauss–Hermite with 40 nodes for every integral (the probability and its first and second derivatives in $D$), each row and outcome centred at the mode $\hat z$ of $\ln\phi(z) + \sum_m \ln\Phi(z + D_m)$ (strictly concave in $z$, so a few vectorized Newton steps find it) and scaled by $\hat s = (-\partial^2/\partial z^2)^{-1/2}$ there, on the log scale. **The error budget,** asserted by test 7 on the bundled data and on a stress set with probabilities down to $10^{-50}$: $|\Delta\ln P| \le 10^{-12}$ for every row and outcome, which bounds the relative error of $\ell$ by $10^{-12}$; the derivative integrals within $10^{-10}$ relative to $P$. **Why not plain Gauss–Hermite:** it meets the target on data like the bundled set (40 nodes, $9 \times 10^{-14}$), but not for small probabilities (above), which the separation rule needs. **Why not Stata's rule:** `mprobit` uses Gauss–Laguerre after Dunnett's reduction ("the weights and roots of the Laguerre polynomial of order K"; [R] mprobit); an independent rule keeps the package's code independent of the reference. **Added acceptance criterion:** the package's probit fit time on $n = 2{,}000$ and $J = 4$ (the bundled data) is measured at M3p and reported (Section 8).
- **MD4. The probit references** (CONVENTIONS 7, three independent implementations). **Decided as proposed.**
  - **Stata:** `mprobit` itself, at `intpoints(100)` and the 1e-14 tolerances, for every SE case. M0 shows no hand-written evaluator is needed: at 30 or more points `mprobit`'s coefficients are within $2.8 \times 10^{-15}$, its SEs within $6.4 \times 10^{-11}$ and its $\ell$ within $9 \times 10^{-16}$ of the integrate() reference (Section 2). Its evaluator is `mprobit_lf` with `e(ml_method)` "e1" (analytic first derivatives, numerical Hessian; M0 j), and the Hessian's numerical error is that $6.4 \times 10^{-11}$. At its defaults (15 points, default tolerances) it is $1.6 \times 10^{-8}$ off in the coefficients, which misses the $10^{-8}$ convergence requirement, so the defaults are not used. The margins: `margins` after `mprobit`. In M0 its AMEs, even at the 15-point default fit, are within $1.3 \times 10^{-8}$ (estimates) and $7.5 \times 10^{-8}$ (SEs) of the formula at the integrate() reference, with the Jacobian by numDeriv's Richardson extrapolation (`m0_r_probit_margins.R`); its sums across outcomes are $5 \times 10^{-11}$, from numerical derivatives. That passes the $10^{-6}$ rule with room. **M2 result:** Stata's MEMs come from margins with numerical derivatives; their largest gap from the R reference is 1.5e-7 (probit) and 1.2e-7 (logit), within the 1e-6 rule; nlcom is not used because the probit's probabilities are integrals.
  - **R, for the reference files:** the base-R reference prototyped in M0 (`m0_r_probit.R`): every probability and derivative integral by `stats::integrate()` at `rel.tol = 1e-12` (with an absolute floor of at most $10^{-13}P$ for derivative integrands that change sign), a Newton polish to $g'H^{-1}g < 10^{-24}$, and the observed information. From `mprobit`'s 500-point estimate it took one iteration (max $|g|$ $1.2 \times 10^{-13}$), **12.5 s per iteration** (score and Hessian, 20,000 integrals), 0.5 s per log likelihood.
  - **R, for the Monte Carlo:** `integrate()` is too slow. A replication needs two probit estimations (unweighted and weighted; the other SE cases reuse them) of about five Newton iterations each, plus the AMEs and their Jacobians for every outcome: about 225 s, so **about 31 hours per design** (156 hours if each of the 10 fits is estimated separately). **Decided:** a composite Gauss–Legendre rule (20 nodes per unit panel on $[-14, 14 + \max(0, -\min_m D_m)]$), which shares no rule or code with the package's adaptive Gauss–Hermite: within $5.6 \times 10^{-16}$ of `integrate()` in every probability on script 28's data, its score and Hessian within $1.3 \times 10^{-15}$, **0.72 s per score-and-Hessian evaluation**, so about 13 s per replication and **about 2 hours per design** (9 hours estimating every fit separately). It is checked against the integrate() reference on every 25th replication, as script 25 checks `marginaleffects`.
- **MD5. Stata's `probitparam`.** **Decided:** the probit uses Stata's default normalization (each error's variance 1); `probitparam` is not offered, and the README says why: it describes the same model with every coefficient divided by $\sqrt2$, and Stata 19's `probitparam` SEs and $z$ statistics differ from what that rescaling implies (the SEs are $2^{-1/4}$ times the default's instead of $2^{-1/2}$), so a comparison with Stata should use `mprobit`'s default. **The discrepancy is to be reported to StataCorp** (owner decision): a short reproduction on one of Stata's own example datasets and a draft report were prepared in M2 (scratch, not committed); the owner sends it. In M0 it was seen on script 28's data, all 15 coefficients, exactly $2^{-1/4}$.
- **MD6. Test (a) is on by default and test (b) off** (decided; the proposal had both off). "Tests of each predictor across outcomes" is shown by default, **because it does not depend on the base outcome**: each predictor's coefficients are tested in every equation at once, so the statistic is the same whichever outcome is the base, unlike the coefficients' own $z$ tests, which each compare one outcome with the base. "Tests for combining outcomes" ($J(J - 1)/2$ rows) is off by default.
- **MD7. Monte Carlo design B's true values** (decided as proposed) include two true nulls (x2's coefficients zero in every equation; Train's slopes equal to Bus's), so that design B measures both tests' size under clustering, as design A of the ordered analysis did for its tests. The nulls do not change the pass condition, which compares the two implementations.

---

### Conventions and exceptions

This analysis follows `CONVENTIONS.md`, cited below as "CONVENTIONS n":
- **Section 1, "The model":** inference and convergence follow CONVENTIONS 3; the outcome rules, data handling, separation and weights follow CONVENTIONS 4.
- **Section 2:** follows CONVENTIONS 6.2, every R entry verified by running R in M0.
- **Section 3:** follows CONVENTIONS 5 (messages and labels), 6 (bridges) and 8 (shared building blocks: the term keys, factor handling, weights, Notices, syntax quoting and `ml_common.R`).
- **Section 4:** follows CONVENTIONS 7 (validation, the Monte Carlo and the UI suite).

Departures from Stata and R, made under CONVENTIONS 2.3; each is recorded in Section 2, in the README's known behaviors (M7) and in the message the user sees:
- **the base outcome is the first category, not the most frequent** (decision 3; Stata's default, M0 a). This agrees with `multinom` and departs from Stata and from `vglm`'s default (the last level);
- **two-category outcomes are rejected** (as the ordered analysis); Stata and R fit them as a binary logit (M0 h);
- **more than 10 categories get a WARNING and more than 30 are rejected** (MD1); `mlogit` fits 120 (M0 a);
- **separation is rejected or, for a level all in one outcome, the level omitted** (Section 1; MD2). Stata reports such fits as converged, often without a message (M0 h);
- **probability weights with model-based SEs are rejected for both links.** `mlogit` refuses them too (r(198)), but `mprobit` accepts them and reports model-based SEs 44% too small (M0 j), so for the probit this departs from Stata;
- **the probit's model test is LR under OIM** (CONVENTIONS 3), where `mprobit` reports a Wald test even under OIM and stores no `e(ll_0)` (M0 j);
- **the tests of each predictor cover factors,** which `mlogtest, wald lr` leaves out (M0 g).

The log-likelihood label follows CONVENTIONS 5, as in the other analyses: "Log likelihood" unless weights are set. Stata writes "Log pseudolikelihood" under any robust or clustered fit (M0 d, j).

Exceptions and additions to CONVENTIONS, each with its reason:
1. **The "R equivalent" block (CONVENTIONS 6.4)** for the logit, as built in R2d of 1.0.0 (2026-11-12): the README's "Multinomial regression in R", run by `tests/testthat/test-mnreg-r-equivalent.R`. `nnet::multinom` at `reltol = 1e-16, abstol = 1e-300` (the defaults stop $4.9 \times 10^{-5}$ from the MLE, Section 2) with `model = TRUE`, finished by one Newton step from the score and information of Section 1 (under weights the search stops $1.1 \times 10^{-6}$ from the MLE on the bundled data, and a new search does not move), then refitted at the result with `maxit = 0`. `sandwich::sandwich()` × $n/(n-1)$ and `vcovCL(type = "HC0", cadjust = TRUE)`; the $z$ tests written out, because lmtest's `coeftest()` does not take `multinom`'s matrix of coefficients; `marginaleffects` with `numderiv = "richardson"` for the AMEs and predictive margins. Base R for the MEMs at factor proportions, the tests of each predictor (LR from refits, or Wald) and the tests for combining outcomes: Wald on the slope contrasts, or LR against the constrained model, whose log likelihood is that of a `multinom` fit with the two outcomes merged plus the constant split of the merged outcome, $W_a \ln(W_a/(W_a+W_b)) + W_b \ln(W_b/(W_a+W_b))$ (the constrained logit factors exactly into the two); on the bundled data its statistics are within $5.1 \times 10^{-14}$ of the module's, which fits the constrained model by Newton steps. **For the probit there is no block:** no R package fits this model (Section 2, "The probit in R"), so the block would be the base-R likelihood itself.
2. **The probit's Stata reference uses `intpoints(100)`, not `mprobit`'s default of 15** (MD4): at 15 points the coefficients are $1.6 \times 10^{-8}$ from the integrate() reference, outside CONVENTIONS 3's $10^{-8}$.
3. **All Stata code is validation-only and never ships:** scripts 28, 30 and 31 and the user-written commands (SPost13). They live in `validation/` and `jamovi_dev\tools\stata_ado`, outside the module. At the next build the `.jmo` listing is checked: no `.do`, `.ado`, `.log` or `.dta` file and nothing from `validation/` or `uitest/` (hard rule 7).

---

## 1. The model

$y_i \in \{1, \dots, J\}$, $J \ge 3$, is row $i$'s outcome, in the order of recommendation 8; $b$ is the base outcome (decision 3). $x_i$ holds the $k$ columns of the design, the intercept first, then the covariates and the factors' treatment indicators. $\beta_j$ is outcome $j$'s coefficient vector, with $\beta_b = 0$; $\theta = (\beta_j)_{j \ne b}$ stacks the others in outcome order, $q = (J - 1)k$ parameters. $\eta_{ij} = x_i'\beta_j$, so $\eta_{ib} = 0$. $y_{ij} = \mathbf 1(y_i = j)$. $w_i > 0$ is the probability weight ($w_i = 1$ unweighted), $n$ the number of rows used, $W = \sum_i w_i$, $W_j = \sum_i w_i y_{ij}$, and $G$ the number of clusters.

### The logit (multinomial logit)

$$P_{ij} = \frac{\exp(\eta_{ij})}{\sum_{m=1}^J \exp(\eta_{im})}, \qquad \ell(\theta) = \sum_i w_i \sum_j y_{ij} \ln P_{ij}.$$

- **Relative risk:** $P_{ij}/P_{ib} = \exp(\eta_{ij})$, so $\exp(\beta_{jv})$ is the relative risk ratio of outcome $j$ against the base for a one-unit change in column $v$ (Stata's `rrr`).
- **The score of row $i$:** $s_i = w_i\,\big((y_{ij} - P_{ij})_{j \ne b}\big) \otimes x_i$, that is, $\partial \ell_i / \partial \beta_j = w_i (y_{ij} - P_{ij}) x_i$.
- **The observed information** equals the expected information, because the link is canonical:
$$H = \sum_i w_i \left[\operatorname{diag}(P_{i,-b}) - P_{i,-b} P_{i,-b}'\right] \otimes x_i x_i',$$
with $P_{i,-b}$ the vector of row $i$'s probabilities without the base. In blocks, $H_{jm} = \sum_i w_i P_{ij}(\delta_{jm} - P_{im})\,x_i x_i'$.
- **Numerical stability:** $\ln P_{ij} = \eta_{ij} - \operatorname{lse}(\eta_{i\cdot})$, with the log-sum-exp taken after subtracting $\max_m \eta_{im}$, so no probability is formed by subtraction.

### The probit (multinomial probit with independent errors)

$U_{ij} = \eta_{ij} + \varepsilon_{ij}$ with $\varepsilon_{ij}$ independent standard normal, and $y_i = \arg\max_j U_{ij}$. This is Stata's `mprobit` in its default normalization ("The error terms are assumed to be independent, standard normal, random variables", [R] mprobit). Conditioning on $\varepsilon_{ij} = z$, with $D_{ijm} = \eta_{ij} - \eta_{im}$,

$$P_{ij} = \int_{-\infty}^{\infty} \phi(z) \prod_{m \ne j} \Phi(z + D_{ijm})\,dz,$$

a one-dimensional integral for any $J$ (Stata reduces it the same way, by Dunnett's result for an exchangeable correlation of the differences, $\rho = 1/2$; [R] mprobit, Methods and formulas).

- **The two normalizations.** By default $\operatorname{Var}(\varepsilon_{ij}) = 1$, so each difference $\varepsilon_{ij} - \varepsilon_{ib}$ has variance 2. With `probitparam`, Stata fixes the variance of the differences at 1 (each error's variance at 1/2), which divides every coefficient by $\sqrt 2$ and every variance by 2, and leaves the probabilities, the log likelihood and the marginal effects unchanged: on the M0 data every `probitparam` coefficient is 0.707106781187 times the default's, and the log likelihoods are equal (M0 j). The module uses the default (recommendation 10).
- **Derivatives in $D$.** For row $i$, outcome $j$ and the $J - 1$ differences $D_m = D_{ijm}$, every derivative is again one integral:
  - $g_m = \partial P_{ij}/\partial D_m = \int \phi(z)\,\phi(z + D_m) \prod_{l \ne m} \Phi(z + D_l)\,dz$;
  - $h_{mm} = \partial^2 P_{ij}/\partial D_m^2 = -\int \phi(z)\,(z + D_m)\,\phi(z + D_m) \prod_{l \ne m} \Phi(z + D_l)\,dz$;
  - $h_{ml} = \int \phi(z)\,\phi(z + D_m)\,\phi(z + D_l) \prod_{r \ne m, l} \Phi(z + D_r)\,dz$ for $l \ne m$.
- **The chain to $\theta$.** $D_{ijm} = x_i'(\beta_j - \beta_m)$ is linear in $\theta$: $\partial D_{ijm}/\partial \beta_r = (\delta_{rj} - \delta_{rm})\,x_i$ for $r \ne b$. Write $M_{ij}$ for the $(J - 1) \times q$ matrix of these rows.
- **The score and the observed information** of row $i$, from its own outcome $j = y_i$:
$$s_i = w_i\,M_{ij}'\,\frac{g}{P_{ij}}, \qquad H = -\sum_i w_i\,M_{ij}'\left[\frac{h}{P_{ij}} - \frac{g g'}{P_{ij}^2}\right]M_{ij}.$$
  This is the observed information; for the probit it differs from the expected information, so the R reference computes it directly (CONVENTIONS 3).
- **The quadrature.** With the Gauss–Hermite nodes $\xi_k$ and weights $\omega_k$ for $\int e^{-t^2} f(t)\,dt$, every integral above is $\int \phi(z)\,h(z)\,dz \approx \pi^{-1/2} \sum_{k=1}^K \omega_k\,h(\sqrt 2\,\xi_k)$. The order $K$ and its error budget are fixed in recommendation 11 from the M0 measurements (Section 0). The nodes and weights are computed once by the Golub–Welsch method and stored. The integrands are evaluated on the log scale (`pnorm(log.p = TRUE)`, `dnorm(log = TRUE)`), with the product formed as a sum of logs and the sum over nodes by log-sum-exp, so a probability far below double precision's smallest normal number still has an accurate logarithm.
- **The probabilities of the other outcomes** (for margins) use the same rule with $j$ set to each outcome.

### The null model

The intercepts-only fit has $\hat P_j = W_j / W$ for both links: in the logit, $\hat\beta_{j,\text{cons}} = \ln(W_j / W_b)$; in the probit, the $J - 1$ intercepts map onto the interior of the simplex, so they too reproduce the shares. Its log likelihood is closed-form, $\ell_0 = \sum_j W_j \ln(W_j / W)$. On the M0 data Stata's weighted `e(ll_0)` equals the closed form to all printed digits (−6234.41991510837; M0 d). `mprobit` stores no `e(ll_0)` and reports a Wald model test even under OIM (M0 j), so the probit's LR model test has no Stata counterpart: its null log likelihood is the closed form, which the R prototype confirmed against a probit intercepts-only fit (M0, part 3).

### Estimation

Newton–Raphson on $\ell$ with the observed information $H$, through `ml_newton()` in `R/ml_common.R`, which the binary and ordered analyses share (LOGIT_SPEC Section 1, "Estimation"; ORDINAL_SPEC Section 1):
- **Start:** $\theta = 0$ except the intercepts, set to the null model's MLE ($\ln(W_j/W_b)$ for the logit; for the probit, the null probit intercepts, found by a few Newton steps on the intercepts alone from $\sqrt{6}/\pi$ times the logit's, the scaling `mprobit.ado` uses for its own start).
- **Equilibration and the convergence rule:** as in the other analyses, $g'H^{-1}g \le 10^{-20}$ and $\max_j |d_j| / \sqrt{(H^{-1})_{jj}} \le 10^{-8}$, a limit of 300 iterations, and step-halving.
- **Concavity:** the logit's $\ell$ is concave ($\ln \sum \exp$ is convex), and strictly concave when the design has full column rank, because each $\operatorname{diag}(P) - PP'$ is positive definite on the non-base outcomes. The probit's $\ell$ is concave too (checked in M1):
  - $P_{ij}(\theta) = \int \mathbf 1\{(\varepsilon, \theta) \in C_{ij}\}\,\phi_J(\varepsilon)\,d\varepsilon$, where $C_{ij} = \{(\varepsilon, \theta) : x_i'(\beta_j - \beta_m) + \varepsilon_j - \varepsilon_m \ge 0 \text{ for every } m \ne j\}$ is the Gaussian measure of a set defined by inequalities that are linear **jointly** in the errors $\varepsilon$ and the coefficients $\theta$;
  - $C_{ij}$ is an intersection of half-spaces of $(\varepsilon, \theta)$, so it is convex and its indicator is log-concave; $\phi_J(\varepsilon)$ is log-concave in $\varepsilon$ and constant in $\theta$, so log-concave jointly; their product, the integrand, is log-concave jointly;
  - Prékopa's theorem: "If $f(x, y)$ is a logarithmic concave function of all variables in the vectors $x \in \mathbb R^n$, $y \in \mathbb R^m$, then $\int_{\mathbb R^m} f(x, y)\,dy$ is a logarithmic concave function of the variable $x$" (Prékopa 1980, "Logarithmic concave measures and related topics", in M. A. H. Dempster (ed.), *Stochastic Programming*, Academic Press, 63–82, Theorem 3, read in M1; first published in Prékopa 1973, *Acta Sci. Math. (Szeged)* 34, whose page range is cited as 335–343 and as 339–343 and was not checked against the journal). Integrating out $\varepsilon$ makes $P_{ij}(\theta)$ log-concave in $\theta$;
  - so each $\ln P_{i,y_i}$ is concave, and $\ell = \sum_i w_i \ln P_{i,y_i}$, with $w_i > 0$, is concave.
  - **Uniqueness additionally requires** existence (no separating direction, Section 1, "Perfect prediction and nonexistence") and a negative definite Hessian at the maximum, which needs the design to have full column rank (after collinear terms are omitted). Then the maximum is a strict local maximum, and because the maximizers of a concave function form a convex set, a strict local maximum is the only one. Concavity alone does not give strict concavity: the argument does not show that $\ln P_{ij}$ is strictly concave, so the estimator checks the Hessian at every fit (its Cholesky factorization of the equilibrated information) instead of assuming it. For the logit, full column rank alone gives strict concavity.

### Standard-error options

| Option | Variance estimator | Stata equivalent |
|---|---|---|
| Model-based (OIM), the default | $H^{-1}$ | `mlogit`, `mprobit` (default) |
| Robust | $\frac{n}{n-1} H^{-1}\left(\sum_i s_i s_i'\right) H^{-1}$ | `vce(robust)` |
| Clustered | $\frac{G}{G-1} H^{-1}\left(\sum_g S_g S_g'\right) H^{-1}$, $S_g = \sum_{i \in g} s_i$ | `vce(cluster g)` |

### Inference

- **Coefficient tests:** $z$ and normal-based CIs under every SE type.
- **The model test,** on $(J - 1)(k - 1)$ degrees of freedom (every slope in every equation): the LR test against the null model under OIM, and the Wald test $\hat\theta_S'\hat V_S^{-1}\hat\theta_S$ of the slopes otherwise (CONVENTIONS 3), with the rank rule of the other analyses (`wald_unavailable_rank`).
- **Pseudo $R^2$:** McFadden's $1 - \ell/\ell_0$; shown with weights, with a footnote (CONVENTIONS 4).
- **AIC and BIC:** $-2\ell + 2q$ and $-2\ell + q\ln n$, $q$ counting the identified coefficients and $n$ the rows (as `estat ic`); hidden with weights.

### Relative risk ratios (logit only)

$\exp(\hat\beta_{jv})$, with SE $\exp(\hat\beta_{jv})\,\text{se}_{jv}$ and the CI transformed from $\hat\beta_{jv}$'s; $z$ and $p$ are the coefficient's. The intercept row is the baseline relative risk, with a footnote, as Stata notes "_cons estimates baseline relative risk for each outcome." (M0 a), and as the binary analysis's odds-ratio table shows the baseline odds. The option is disabled under probit, and the table hidden.

### Marginal effects

Every outcome, in one table with an Outcome column (recommendation 12), with delta-method SEs from the selected $\hat V$ and $z$ tests.
- **The derivative of $P_{ij}$ in column $v$:**
  - logit: $\partial P_{ij}/\partial x_v = P_{ij}\left(\beta_{jv} - \bar\beta_{iv}\right)$, $\bar\beta_{iv} = \sum_m P_{im}\beta_{mv}$;
  - probit: $\partial P_{ij}/\partial x_v = \sum_{m \ne j} g_{ijm}\,(\beta_{jv} - \beta_{mv})$, with $g_{ijm}$ the derivative integral above for row $i$ and outcome $j$.
- **AMEs:** $\frac{1}{W}\sum_i w_i\,\partial P_{ij}/\partial x_{iv}$ for a covariate; for a factor level $l$, the discrete change from the reference level, $\frac1W\sum_i w_i\{P_{ij}(x_i^{(l)}) - P_{ij}(x_i^{(0)})\}$, as `margins, dydx(*)` ("dy/dx for factor levels is the discrete change from the base level").
- **MEMs:** the same at $\bar x = \frac1W\sum_i w_i x_i$, every factor indicator at its weighted sample proportion (`margins, dydx(*) atmeans`).
- **Predictive margins:** $\frac1W\sum_i w_i P_{ij}(x_i^{(l)})$ for every level $l$ of every factor and every outcome $j$ (`margins f1`).
- **The sum over outcomes** of each term's effects is zero, because $\sum_j P_{ij} = 1$; the footnote says so. Stata's sums are below $10^{-16}$ (M0 e).
- **Jacobians,** analytic:
  - logit: $\partial P_{ij}/\partial\beta_r = P_{ij}(\delta_{jr} - P_{ir})\,x_i$, and $\partial/\partial\beta_r$ of $P_{ij}(\beta_{jv} - \bar\beta_{iv})$ is $(\beta_{jv} - \bar\beta_{iv})\,\partial P_{ij}/\partial\beta_r + P_{ij}\left(\delta_{jr} e_v - P_{ir} e_v - \sum_m \beta_{mv}\,\partial P_{im}/\partial\beta_r\right)$;
  - probit: $\partial P_{ij}/\partial\beta_r = \sum_{m \ne j} g_{ijm}(\delta_{rj} - \delta_{rm})x_i$, and the derivative of $\partial P_{ij}/\partial x_v$ adds the $h_{ijml}$ integrals: $\sum_{m \ne j}\left[(\beta_{jv} - \beta_{mv})\sum_{l \ne j} h_{ijml}(\delta_{rj} - \delta_{rl})x_i + g_{ijm}(\delta_{rj} - \delta_{rm})e_v\right]$;
  - $\hat V_{\text{AME}} = J\hat V J'$.

### The two tests (decision 1)

Each is a likelihood-ratio test under model-based SEs without weights, and a Wald test with the selected $\hat V$ otherwise (CONVENTIONS 3). Under weights the LR test is not defined (CONVENTIONS 4), so it is always Wald there.

1. **A predictor's coefficients across every equation.** For a covariate $v$: $H_0: \beta_{jv} = 0$ for every $j \ne b$, on $J - 1$ df. For a factor, every level's coefficients in every equation, on $(J - 1)(L - 1)$ df. LR: $2(\ell - \ell_{-v})$, with $\ell_{-v}$ the fit without the predictor on the same rows. Wald: $(R\hat\theta)'(R\hat V R')^{-1}(R\hat\theta)$, with $R$ selecting those coefficients. Stata: `test x1` (Wald) and `lrtest` against the model without x1; SPost13's `mlogtest, wald lr` gives both for every predictor (M0 g).
2. **Combining two outcomes $j$ and $m$** (Long and Freese's test that the two can be merged): $H_0$: every slope is equal, $\beta_{jv} = \beta_{mv}$ for every column $v$ except the intercept, on $k - 1$ df; when $m$ is the base this is $\beta_{jv} = 0$. Every pair of outcomes, $J(J - 1)/2$ rows. LR: $2(\ell - \ell_c)$, $\ell_c$ from the fit with the slopes of $j$ and $m$ constrained equal (the intercepts free). Wald: as above, with $R$ the contrasts. Stata: `test ([Bus]x1 = [Train]x1) ...` (Wald), and `lrtest` against `mlogit ..., constraints()`; SPost13's `mlogtest, combine` and `mlogtest, lrcomb` (M0 g). Stata's own `test [Bus = Train]` is the same Wald test: it equates every coefficient but the intercept (its constraints list x1, x2, 1b.f1, 2.f1 and 3.f1, drops the base level's, and gives $\chi^2(4) = 312.1091620477742$, the value of the explicit contrasts; M0 g).
- **Rank:** when $R\hat V R'$ is not of full rank, the Wald test is blank with the footnote of the other analyses' rank rule.
- **Not offered: tests of the independence of irrelevant alternatives** (decision 2). Cheng and Long (2007, *Sociological Methods & Research* 35(4), 583–600) conclude: "tests of the IIA assumption that are based on the estimation of a restricted choice set are unsatisfactory for applied work." The README says the same.

### Outcome

- **Accepted:**
  - a factor (Nominal or Ordinal in jamovi) with at least three levels present, in the listed order (CONVENTIONS 4); an Ordinal outcome is treated as nominal (its order is not used, only its listed order for the default base and the display);
  - a numeric outcome with at least three distinct values among the rows used, in value order, whatever their spacing or sign (Stata and `multinom` agree, M0 a);
  - **more than 10 categories:** fitted, with the WARNING `dep_many_categories`; **more than 30:** rejected (MD1).
- **The order of the levels,** as the ordered analysis's O4 rule: numeric codes in value order, an Integer factor by its codes (`categories_by_code` when its stored order differs), text in listed order (`categories_alphabetical` when the levels are in exact codepoint order, because the default base is then the alphabetically first; *superseded at M4: mnreg gives no `categories_alphabetical` Notice, Section 3, "M4 design decisions", 5*). The order fixes the default base and the order of the Outcome columns; it does not change the fit.
- **Two categories present** are rejected with `dep_two_categories`, pointing to Binary Regression (as jmv's analysis does: "consider doing a binomial logistic regression").
- **One category present** is rejected with `dep_constant` (Stata: r(148); `multinom`: "need two or more classes").
- **A category with no rows** in the estimation sample is left out, with the INFO Notice `empty_category`, and the tables list the categories present (Stata: k_out = 3; `multinom`: "group 'Train' is empty").

### The base outcome

- **Default:** the first category present in the estimation sample (decision 3), after the empty categories are left out.
- **Whether the default depends on jamovi's level order** (checked against the code and the UI suite, 2026-11-03): only for a Text outcome. The order of the categories is fixed before the default is taken, by three steps:
  - `R/ordreg.b.R`, `ordreg_layer_outcome()` (lines 37–46), called first in `.init()` and `.run()` (`R/mnreg.b.R`, lines 45 and 152–153): a factor with jamovi's integer codes is put in code order, `o <- order(codes)` and `factor(y, levels = levels(y)[o])`; any other factor keeps its listed order, `list(y = y, coded = FALSE, …)`;
  - `R/mnreg_outcome.R`, `mnreg_outcome()`: a factor's categories are its levels present, in that order, `labels <- levels(droplevels(y))` (line 24); a numeric outcome's are its sorted values, `values <- sort(unique(as.numeric(y)))` (line 29);
  - `mnreg_base()`: `if (is.null(baseLevel)) return(1L)` (line 50), the first of those categories.

  So an Integer outcome (Nominal or Ordinal) or a Continuous one has its smallest code as the default base, whatever order jamovi lists the levels in, and a Text outcome has the first level listed in Setup. The `categories_by_code` Notice names the base when an Integer outcome's listed order differs from its code order. The UI suite shows all three cases in both series:
  - **item 7** (`y3n`, a computed integer copied into a Nominal variable, its levels **not** reordered): "'Train' is not a level of 'y3n', so the default base outcome, 1, is used.", with the coefficients of outcomes 2 and 4 against 1. By the level-order rule of CONVENTIONS 4 (observed, not documented), jamovi would list `y3n`'s levels as 4, 2, 1, since its first two values from the top are 2 and 1 (inferred: the item does not check the listed order);
  - **item 17** (a copy of `mode_code`, its levels reordered in Setup to 3, 1, 4, 2, then to 2, 4, 1, 3): the Base outcome box lists 3, 1, 4, 2, and the default base is 1 both times, with the Notice;
  - **item 18** (a Text outcome imported from a CSV in alphabetical order): the default base is Bus, the first level listed, and Car after the levels are reordered in Setup to Car, Bus, Train, Walk.

  The README says the same ("The default base outcome").
- **Chosen:** the Base outcome box (`baseLevel`, a `Level` option bound to the outcome, None meaning the default; recommendation 9). A chosen level that is not a level of the outcome (a stale choice after the outcome changed) or that has no rows in the sample falls back to the default with an INFO Notice (`base_level_stale`, `base_level_absent`). `mnreg_fit()` itself rejects a base that is not a category (`base_level_not_found`), for R users of the estimator, as `binreg_fit()` does.
- **What a change of base changes:** the coefficients, SEs and both relative risk ratio tables, which are contrasts with the base; not the likelihood, the fit statistics, the margins, the predictor tests or the combination tests. In M0, Car's coefficient on x1 with base Train equals minus Train's with base Car (0.299128276057925 both) and the log likelihood is unchanged (M0 a).

### Data handling

- **As in the binary and ordered analyses** (LOGIT_SPEC Section 1, "Data handling"; ORDINAL_SPEC Section 1; CONVENTIONS 4 and 8): listwise deletion, with a Notice; treatment contrasts on the first level present; ordered factors converted to unordered for the predictors; collinear terms omitted, the later term of a set; missing, zero and negative weights as in `ols`, `binreg` and `ordreg`; the few-clusters WARNING; jamovi's data-level weights ignored with a Notice.
- **Clustered fits with few clusters:** the clustered variance has rank at most $G - 1$; with $q = (J - 1)k$ coefficients, the model test and the tests need $G - 1$ at least their df, otherwise they are blank with the rank footnote (the ordered analysis's `constraint_test_rank` rule). The few-clusters WARNING applies below 30 clusters.

### Perfect prediction and nonexistence (M0 part 4)

**The literature** (each citation verified at the publisher's page or Crossref in M0; the statements as noted):
- Albert, A. and Anderson, J. A. (1984), "On the existence of maximum likelihood estimates in logistic regression models", *Biometrika* 71(1), 1–10, doi:10.1093/biomet/71.1.1. The abstract: "For multinomial logistic regression models, we prove existence theorems by considering the possible patterns of data points, which fall into three mutually exclusive and exhaustive categories: complete separation, quasicomplete separation and overlap."
- Santner, T. J. and Duffy, D. E. (1986), *Biometrika* 73(3), 755–758, doi:10.1093/biomet/73.3.755: "The maximum likelihood estimate exists only in (i) [overlap]", with corrected statements and a linear program that classifies the data.
- Lesaffre, E. and Albert, A. (1989), "Partial separation in logistic discrimination", *JRSS B* 51(1), 109–116, doi:10.1111/j.2517-6161.1989.tb01752.x: the case "where the group samples form a set of clusters that are completely separated from each other", with "a non-existence theorem".
- **The definitions,** as restated by Konis (2007, DPhil thesis, Oxford, §1.4, pp. 19–20): $\beta$ gives complete separation if $(\beta_j - \beta_t)'x_i > 0$ for every $i$ in group $j$ and every $t \ne j$; quasi-complete separation if the same holds with $\ge$ and equality for at least one triplet $(i, j, t)$, excluding $\beta = 0$ (Santner and Duffy's correction). Konis notes that quasi-complete separation "does not imply pairwise separation".
- **Not verified:** the 1984 and 1989 papers' own wording of the multigroup definitions and theorems (paywalled; M0 read the abstracts and Konis's restatement). The derivation below does not rely on them: it proves what the module needs directly, for both links.

**The derivation** (both links). Write a direction as $d = (d_j)_{j \ne b}$ with $d_b = 0$, and call it a *separating direction* when
$$(d_{y_i} - d_m)'x_i \ge 0 \quad \text{for every row } i \text{ (with } w_i > 0\text{) and every } m \ne y_i, \qquad d \ne 0.$$
1. **Monotonicity (verified by inspection of the formulas).** Row $i$'s own probability depends on $\theta$ only through the differences $\Delta_{im} = \eta_{i,y_i} - \eta_{im}$, $m \ne y_i$, and is strictly increasing in each: for the logit $P_i = 1/(1 + \sum_{m \ne y_i} e^{-\Delta_{im}})$; for the probit $P_i = \Pr(\varepsilon_m - \varepsilon_{y_i} \le \Delta_{im}\ \forall m)$, a normal distribution function with full support.
2. **A separating direction makes the MLE fail to exist.** Along $\theta + t d$, $t \ge 0$, each $\Delta_{im}$ changes by $t\,(d_{y_i} - d_m)'x_i \ge 0$, so every row's own probability, and $\ell$, is non-decreasing. If every one of these were 0, then for each row $x_i'd_m$ would be equal for all $m$, hence equal to $x_i'd_b = 0$, so $Xd_m = 0$ for every $m$, and $d = 0$ when $X$ has full column rank, a contradiction. So some row's probability rises strictly, and $\ell(\theta + td) > \ell(\theta)$ for every $\theta$ and $t > 0$: the supremum is not attained. This holds for any positive weights, and for any other columns in the model, since $d$ moves only the columns it uses.
3. **Without a separating direction, the MLE exists.** For any $d \ne 0$, some row and some $m$ have $(d_{y_i} - d_m)'x_i < 0$, so $\Delta_{im} \to -\infty$ and $P_i \le \Pr(\varepsilon_m - \varepsilon_{y_i} \le \Delta_{im}) \to 0$ (logit: $\le 1/(1 + e^{-\Delta_{im}})$; probit: $\Phi(\Delta_{im}/\sqrt 2)$), so $\ell \to -\infty$ along every ray. $\ell$ is concave (Section 1, "Estimation"; for the probit by Prékopa's theorem, the argument checked in M1), so its superlevel sets are closed convex sets that contain no ray, hence bounded, and the maximum is attained. For the logit it is unique (strict concavity with full-rank $X$); for the probit it is unique when, in addition, the Hessian at the maximum is negative definite (Section 1, "Estimation"), which the estimator checks at every fit and which held at every identified M0 fit.
4. So, for both links, **the MLE exists if and only if the data have no separating direction**, which is Albert and Anderson's overlap. Separation is a property of the data and the design, not of the link: every M0 case behaves the same way under `mlogit` and `mprobit` (below).

**The single-column check: which contrasts.** Take $d$ to use only column $c$ and the intercept: $d_m$ gives outcome $m$ the line $L_m(x) = \alpha_m + \gamma_m x$, with $L_b = 0$. The direction separates exactly when every row's value $x_{ic}$ lies where its own outcome's line is on the upper envelope $\max_m L_m$.
- **Claim:** such a $d$ exists if and only if the outcomes present split into two non-empty groups $S$ and $T$ with $\max(x_c \mid y \in S) \le \min(x_c \mid y \in T)$ (or the mirror). *If:* with the base in $S$, set $L_m = 0$ on $S$ and $L_m = x - c_0$ on $T$, $c_0$ between the two sides; with the base in $T$, $L_m = c_0 - x$ on $S$ and 0 on $T$. *Only if:* the upper envelope of the lines is convex and piecewise linear. If it is a single line, every outcome whose line differs from it attains the envelope nowhere (a different line below it everywhere is parallel and strictly below), so has no rows, a contradiction; so all lines are equal to the base's, 0, and $d = 0$. Otherwise let $t_1$ be its first break point: the outcomes whose line is the leftmost piece, $S$, attain the envelope only on $(-\infty, t_1]$ and the others only on $[t_1, \infty)$, which is the split. Ties at $t_1$ give quasi-complete separation.
- **So the O3g argument transfers to splits of the outcome set into two groups, not to pairwise contrasts.** One outcome against all the others is a special case ($S = \{j\}$); one outcome against the base alone, or one pair of non-base outcomes, is not: with the other outcomes overlapping both, the MLE is finite. This is the multinomial form of the ordered model's lesson (ORDINAL_SPEC Section 1, "Separation in the generalized model"), where a covariate that separates one split only has a finite MLE under proportional odds.
- **For a factor level's 0/1 indicator** (every level, the reference level included, since its indicator is in the span of the intercept and the others): a split exists exactly when the level has **no rows in some outcome** ($S$ = that outcome; the level's rows lie in $T$), or some outcome occurs **only** at that level. Both are an empty cell of the level-by-outcome table. A level all of whose rows are one outcome is the extreme case. So an empty cell anywhere in a factor's level-by-outcome table makes the MLE fail to exist, whatever else is in the model.

**The tests of each claim on the part 2 (h) cases** (M0 h; Stata at default and at 1e-14 tolerances; R from `m0_r_edge.R`, whose Newton fit is a scratch prototype of the rule, not package code):

| Case | Construction | Theory | Pre-fit check | `mlogit` | `mprobit` | `multinom` / `vglm` | Prototype rule |
|---|---|---|---|---|---|---|---|
| x_rest | x separates Walk from the rest | infinite | split {Car, Bus, Train} \| {Walk}, complete | r(430) after 300 iterations, max \|b\| 712, "321 observations completely determined" | converged = 1 after 7 iterations, max \|b\| 1,930 (SE 56,145), no message | `multinom`: convergence code 0, max \|b\| 470, no warning; `vglm`: "fitted probabilities numerically 0 or 1 occurred", half-step warnings | rejected; C1 2,000 rows, C2c $2.8 \times 10^{-26}$ |
| x_restq | the same, 10 rows of each side tied at 1 | infinite | the same split, quasi | r(430), max \|b\| 709 | — | code 0, max \|b\| 1,800 | rejected; C2b, C2c $1.8 \times 10^{-22}$ |
| x_block | x separates {Car, Bus} from {Train, Walk} | infinite | split {Car, Bus} \| {Train, Walk}, complete | r(430), max \|b\| 713 | — | code 0, max \|b\| 1,402 | rejected; C2b (C2c 0.042) |
| x_pb | x separates Bus from Car (the base) only | **finite** | passes | converged, 5 iterations, max \|b\| 6.799 (SE 0.325) | converged, max \|b\| 5.10 | both 6.799 | fitted |
| x_pn | x separates Bus from Train only | **finite** | passes | converged, max \|b\| 3.948 | converged, max \|b\| 2.93 | both 3.948 | fitted |
| f_one | a level (40 rows) all Bus | infinite | three empty cells | converged = 1, max \|b\| 18.7 (SE 1,853), "6 observations completely determined"; at 1e-14 max \|b\| 507, rank of e(V) 15 of 28 | r(430) | code 0, 16.1 / 19.0 | rejected (C2b, C2c 0) |
| f_never | a level (120 rows) never Walk | infinite | one empty cell (level, Walk) | converged = 1, max \|b\| 16.9 (SE 944), **no message**; at 1e-14 converged = 1, rank of e(V) **1 of 28**, SE 11.9 million | r(430) | code 0, 13.9 / 16.1, no warning | rejected (C2c $3.8 \times 10^{-23}$) |
| f_nobase | a level (120 rows) never Car (the base) | infinite | one empty cell | converged = 1, max \|b\| 18.5 (SE 719), no message; at 1e-14 r(430) | — | code 0, 15.6 / 18.3 | rejected (C2b) |
| f_refnw | the reference level never Walk | infinite | one empty cell (reference level) | converged = 1, SE 580, no message; at 1e-14 r(430) | — | code 0, 13.1 / 19.2 | rejected (C2b) |
| f_rare | a level with every outcome, Walk once | **finite** | passes | converged, max \|b\| 2.555 (SE 1.03) | converged, 1.47 | both 2.555 | fitted |
| f_single | a one-row level | infinite | three empty cells | converged = 1, SE 1,834, "1 observation completely determined"; at 1e-14 rank 3 of 28 | — | code 0 | rejected |
| comb | Walk exactly when x1 + x2 > its 80th percentile | infinite | passes (no single column splits) | r(430), max \|b\| 169, "366 observations completely determined" | converged = 1, max \|b\| 436 (SE 8,213), no message | code 0, max \|b\| 364; `vglm` warnings | rejected (C1 2,000 rows, C2b, C2c $5 \times 10^{-26}$) |
| cpair | Bus exactly when x1 + x2 > 0 among Car and Bus rows | **finite** | passes | converged, max \|b\| 1.739 | converged, 1.30 | both 1.739 | fitted |
| nc1 | row 1 duplicated with x1 = 200, Walk | **finite** | passes | converged, max \|b\| 1.099; "1 observation completely determined" | — | 1.099 / 1.06 (`vglm` stops at a half-step) | fitted (C1 1 row; C2a, C2b, C2c none: $\kappa$ 21, C2c 0.0058) |
| nc2 | nc1 with x1 × $10^5$ | **finite** | passes | converged | — | as nc1 | fitted (as nc1) |

Every infinite case is caught twice, by the pre-fit check (all but `comb`) and by the after-fit rule (all of them), and every finite case passes both. The three finite separation cases (x_pb, x_pn, cpair) are the evidence that pairwise contrasts must not be checked: each has a covariate (or combination) that separates two outcomes perfectly, yet `mlogit`, `mprobit`, `multinom`, `vglm` and the Newton prototype all converge to the same finite estimates.

**What Stata does, in short:** for a covariate split it stops with r(430) but posts e(b); for an empty cell of a factor it usually reports "converged = 1" with SEs in the hundreds to millions and often no message at all (f_never); `mprobit` reports "converged = 1" for a covariate split (x_rest) and a combination (comb). So a converged status is no evidence that the estimates exist (as found for gologit2, ORDINAL_SPEC Section 1).

**The rule** (both links; OWNER DECISION MD2 for the factor part):
1. **Before fitting, a single column that splits the outcomes** (`separation_split`, `separation_split_quasi`). For each covariate $c$ in the estimation sample (after listwise deletion and the dropping of zero and negative weights), with each outcome's range $[\text{lo}_j, \text{hi}_j]$ of $x_c$: the model is rejected when some value $t$ has every outcome entirely on one side ($\text{hi}_j \le t$ or $\text{lo}_j \ge t$) with both sides non-empty; complete when no outcome touches $t$ from both sides and the inequality is strict, quasi-complete otherwise. Checking $t$ at each $\text{lo}_j$ and $\text{hi}_j$ suffices ($O(J^2)$ per column). The message names the two groups of outcomes and, if quasi, the value.
2. **Before fitting, a factor's level-by-outcome table** (repeated until nothing changes, as the binary rule):
   - a level all of whose rows are one outcome is **omitted with its rows**, with a WARNING (`level_predicts_outcome`), as the binary and ordered analyses do; a reference level in this position is handled by `reference_changed`;
   - a level with **an empty cell but rows in two or more outcomes** is **rejected** (`level_outcome_empty`), naming the level and the outcomes it never has (MD2).
3. **After fitting, a combination** (`separation_combination`): the binary and ordered rule, extended to $J - 1$ equations. C1: some row has a fitted probability numerically 0 for an outcome it does not have, $\ln P_{ij} < \ln 2^{-53}$ for some $j \ne y_i$ (an own-category probability of numerically 1 implies this). Together with C2a (the rise along the last Newton direction at every $t = 2, \dots, 2^{20}$ above $10^{-10}|\ell|$), C2b (the equilibrated information degenerating) or C2c (some coefficient's relative information $H_{pp} / \sum_i w_i x_{ip}^2$ below $10^{-10}$, over every coefficient of every equation).
   - **Why C1 is on the other outcomes' probabilities:** an empty-cell direction (f_never) drives P(Walk) to 0 for the level's rows without driving their own probabilities to 1, which are shared among the other outcomes. In the binary model the two conditions are the same.
   - **The calibration** (prototype, logit): the infinite cases' C2c lies between $10^{-26}$ and $10^{-22}$ where it decides; the finite cases' smallest is 0.0058 (nc1). As in the other analyses, the limit of $10^{-10}$ has many orders of magnitude on either side. M3 recomputes the calibration with the package's code, and M3p for the probit.
4. **The probit uses the same rule.** Steps 1 and 2 depend only on the data. In step 3, C2c uses the probit's observed information.

### Probability weights

As in the binary and ordered analyses (LOGIT_SPEC Section 1, "Probability weights"; CONVENTIONS 4):
- **Model-based SEs with weights are rejected,** for both links. `mlogit`: "pweights not allowed with option vce(oim)", r(198) (M0 d). `mprobit` accepts the request and reports model-based SEs (above), which the module does not reproduce.
- **Robust and clustered SEs** with weights are the pseudo-ML sandwich, with $n$ and $G$ counting rows and clusters (M0 b: the same multipliers, within $2.6 \times 10^{-16}$).
- **Hidden under weights,** each with a footnote: AIC and BIC (`estat ic` computes them from the pseudo-likelihood without comment, AIC 10925.169; M0 f), and every LR test (the model test and both tests are Wald). Pseudo $R^2$ is shown with its footnote (Stata shows 0.0163 weighted robust).

### Out of scope for version 0.5

- Tests of IIA (decision 2) and the probit with correlated errors (decision 4).
- Alternative-specific variables (conditional, mixed and nested logit; `cmclogit`, `cmmprobit`; `mlogit::mlogit` with long-format data), which need data in long format: a possible future choice-model analysis.
- Bias-reduced or penalized estimates under separation (Firth-type; `brglm2::brmultinom`), and the stereotype logit (`slogit`).
- A score wild cluster bootstrap (deferred module-wide, ORDINAL_SPEC Section 1).

### Relation to jamovi's Multinomial Logistic Regression (M0 part 1)

jmv 2.8.0, bundled with jamovi 2.7.41, has `logRegMulti` (menu "Regression > Logistic Regression > N Outcomes"; jamovi-full.yaml, and its R code read from the installed package's lazy-load database). Its R code fits each model with
`nnet::multinom(formulas[[i]], data = data, model = TRUE, trace = FALSE, weights = self$weights)`
(nnet 7.3-20 in jamovi's R library), so it is logit only, at `multinom`'s defaults. Its options, from `jamovi-full.yaml`:
- **Variables:** `dep` ("Dependent Variable", `permitted: factor`), `covs`, `factors`, `blocks` (model comparison, "Blocks"), and `refLevels` ("Reference Levels", an Array of `var` and `ref`, which also sets the outcome's base: `getReferenceLevels()` takes the chosen level, else the first level as listed).
- **Fit statistics:** `modelTest` ("Overall model test", default no), `dev` ("Deviance", default yes), `aic` (yes), `bic` (no), `pseudoR2` (NMXList: `r2mf` "McFadden's R²", `r2cs` "Cox & Snell's R²", `r2n` "Nagelkerke's R²"; default `r2mf`).
- **Tests:** `omni` ("Likelihood ratio tests", default no): per-term LR tests from `car::Anova(model, test = "LR", type = 3, singular.ok = TRUE)` (car 3.1-3), which is decision 1's test (a) under OIM. Model comparisons between blocks by LR.
- **Estimates:** `ci` ("Confidence interval", default no) and `ciWidth`; `OR` ("Odds ratio", default no), `ciOR`, `ciWidthOR`. The coefficient table ("Model Coefficients - {dep}") has the outcome as its first column, then Predictor, Estimate, SE, "Z" and p, with the CIs from `confint()` (Wald, for `multinom`). The "Odds ratio" column is $\exp(b)$, which is the relative risk ratio.
- **Marginal means:** `emMeans` ("Marginal Means", terms), `ciEmm`, `ciWidthEmm`, `emmPlots` (default yes), `emmTables` (no), `emmWeights` ("Equal cell weights", default yes): `emmeans::emmeans(model, ~ dep + term, type = "response", cov.reduce = ...)` (emmeans 1.11.1), predicted probabilities at the covariates' means (or mean ± 1 SD), averaged over factor levels with equal weights by default. These are not predictive margins (which average over the rows), and there are no marginal effects.
- **Data checks:** a two-level outcome is rejected ("The dependent variable "{dep}" has only two levels, consider doing a binomial logistic regression."); negative data-level weights are rejected; empty data and single-level variables are rejected.
- **What it lacks:** probit; robust and clustered SEs; probability weights (its `weights = self$weights` are jamovi's data-level frequency weights, `weightsSupport` not set, so jamovi's default applies); average marginal effects and MEMs; predictive margins over the sample; the test for combining outcomes; Wald versions of the tests; any separation check.
- **Its estimates and SEs:** at `multinom`'s defaults, $4.9 \times 10^{-5}$ (coefficients) and $2.5 \times 10^{-6}$ (SEs) from the MLE on the M0 data, outside the $10^{-6}$ parity rule (Section 2). Under separation `multinom` reports convergence code 0 and no warning (M0 h).

---

## 2. Relation to R defaults

This section follows CONVENTIONS 6.2 and 7. Every R entry is verified output on script 28's data (`validation/output/28_sim_multinomial.dta`) from `m0_r_logit.R`, `m0_r_probit.R` and `m0_r_edge.R`. "rel" is the largest relative difference; "the MLE" is the scratch Newton reference (gradient $5.6 \times 10^{-14}$), whose log likelihood equals Stata's `e(ll)` exactly. Stata's own values are from its default tolerances unless marked, which sit $5.3 \times 10^{-9}$ (unweighted) and $5.3 \times 10^{-8}$ (weighted) from the MLE in the coefficients (M0 i), so differences from Stata below those sizes are Stata's convergence error.

| Issue | Stata (M0) | R default (verified) | Module's choice | Why |
|---|---|---|---|---|
| Parameterization | $\ln(P_j/P_b) = x'\beta_j$, $\beta_b = 0$; the base equation is in e(b) with omitted (`o.`) coefficients (a) | `multinom`: the same, rows of `coef()` the non-base levels; `vglm(multinomial)`: the same, coefficients ordered by term then equation (`(Intercept):1`, `(Intercept):2`, …) | The same; Coefficients by outcome, then term | Stata and R agree |
| Base outcome | The most frequent outcome (`y_perm`: base 3, its most frequent code); `baseoutcome(#)` names a value, and a value that is not an outcome is an error, "basecategory not found", r(111) (a) | `multinom`: the first level; `vglm(multinomial)`: the **last** level by default ("log(mu[,1]/mu[,4])", …), the first with `refLevel = 1` | The first category present, with a Base outcome option (decision 3) | R's `multinom` and `lm()`'s convention; `vglm` users must set `refLevel = 1` |
| Numeric outcome | Any numeric codes, in value order: non-integer, gapped and negative codes give e(b) identical to codes 1 to 4 (mreldif 0); equations named by value or value label (a) | `multinom` accepts a numeric response, levels in value order: the same coefficients exactly (rel 0) | Accepted, in value order | Agrees |
| Many categories | 25, 50, 51, 60 and 120 categories all fit (120 in 3.7 s); `mprobit`: "the maximum number of outcomes is 30" (error 149, from `mprobit.ado`) (a) | `multinom` fits 25 and 120 categories (x1, x2, f1) and stops at 170 with "too many (1020) weights": nnet's default `MaxNWts = 1000` counts $(k + 1)J$ weights | WARNING above 10, rejected above 30 (MD1) | A nominal outcome with dozens of categories is almost always a measurement put in the wrong box |
| Two categories | Fitted, equal to `logit` (x1 0.0591004780841048 both) (h) | `multinom`: fits the binary logit (rel $2.8 \times 10^{-5}$ from `glm`, its default tolerance); `vglm`: the same | Rejected, pointing to Binary Regression | As the ordered analysis |
| One category | r(148) (h) | `multinom`: "need two or more classes to fit a multinom model"; `vglm`: "the response matrix does not have 2 or more columns" | Rejected, `dep_constant` | Agrees |
| An empty category | Uses the categories present (k_out = 3) (h) | `multinom`: warning "group 'Train' is empty", and fits without it | Dropped with an INFO Notice | Agrees |
| Model-based SE | Inverse observed information (= expected for the logit): Mata's analytic $H^{-1}$ reproduces e(V) within $6.9 \times 10^{-18}$ (a) | `vcov(multinom)`: the inverse of `multinomHess()`, analytic; at the default fit its SEs are $2.5 \times 10^{-6}$ from Stata's (the fit itself is $4.9 \times 10^{-5}$ off), at the tight fit $1.2 \times 10^{-11}$ from the MLE's. `vcov(vglm)` (Fisher scoring, expected information): $1.2 \times 10^{-13}$ from the inverse observed information, so they coincide for the logit, as the canonical link implies | Observed information | Agrees |
| Convergence | Default within $1.23 \times 10^{-9}$ of the 1e-14 fit unweighted (4 and 5 iterations), $1.32 \times 10^{-8}$ weighted; the score sum $4.5 \times 10^{-7}$ at the default fit and $1.2 \times 10^{-13}$ at the tight one (i) | `multinom`: `maxit = 100`, `abstol = 1e-4`, `reltol = 1e-8` (BFGS, `nnet`'s defaults): **$4.9 \times 10^{-5}$ from the MLE, convergence code 0**; at `reltol = 1e-16, abstol = 1e-300` (any `maxit` from 100 to 10,000) $8.7 \times 10^{-11}$. `vglm.control()`: `epsilon = 1e-07`, `maxit = 30`: $1.4 \times 10^{-12}$ (5 iterations); `epsilon = 1e-14`: $9.0 \times 10^{-15}$ | Tight Newton–Raphson; the R reference: `multinom` at `reltol = 1e-16` with Newton polish, cross-checked by `vglm(epsilon = 1e-14)` | `multinom`'s defaults fail the $10^{-6}$ parity rule; Stata's weighted defaults miss CONVENTIONS 3's $10^{-8}$, so the references use 1e-14 |
| Robust SE | $\frac{n}{n-1}$: mreldif $1.1 \times 10^{-16}$ (unweighted) and $1.9 \times 10^{-16}$ (weighted); a multiplier of 1 gives $1.6 \times 10^{-5}$, $n/(n-k)$ $2.3 \times 10^{-4}$ (b) | `sandwich::sandwich(multinom)` works (sandwich has `estfun.multinom`) with multiplier 1: $4.4 \times 10^{-10}$ from the hand sandwich; × $n/(n-1)$ it is $1.4 \times 10^{-9}$ from Stata's SEs. `sandwich` has no method for `vglm` ("no applicable method for 'estfun'") | Stata's rule | CONVENTIONS 3, applied by hand in R |
| Clustered SE | $\frac{G}{G-1}$ alone: $1.1 \times 10^{-16}$ (unweighted), $2.6 \times 10^{-16}$ (weighted); with $(n-1)/(n-k)$ $4.9 \times 10^{-4}$ (b) | `vcovCL(multinom, cluster = ~ cluster_id)` (default `cadjust`, $G/(G-1)$; the same with `type = "HC0"`): $1.7 \times 10^{-9}$ from Stata | Stata's rule | R's default already agrees (CONVENTIONS 2.1) |
| Weights | Pseudo-ML; `vce(oim)` with pweights refused, "pweights not allowed with option vce(oim)", r(198); pweights alone imply robust (d) | `multinom(weights = w)` gives the pseudo-ML estimates ($3.6 \times 10^{-8}$ from the weighted MLE) but its model-based SE treats `w` as frequency weights: [Bus]x1 0.0409 against Stata's weighted robust 0.0726. The weighted sandwich × $n/(n-1)$ and the clustered one match Stata within $1.2 \times 10^{-8}$ (Stata's weighted defaults), on a fit made with `model = TRUE`. Without it, `estfun.multinom()` (sandwich 3.1-3) reads the weights from `model.frame(fit)`, which nnet rebuilds without them, so `sandwich()` and `vcovCL()` use unweighted scores with no message: on the bundled data the robust and clustered SEs were up to 65% off (found in R2d of 1.0.0) | Rejected under OIM; sandwich otherwise | R's default SEs are far too small |
| Inference | $z$ under every vce; the model test LR under OIM and Wald under robust and clustered, on 12 df (c) | `summary(multinom)` gives SEs only (no $z$ or $p$); jmv computes $z$ itself | $z$ | Stata |
| Model test | LR $\chi^2(12) = 637.139$ (OIM); Wald 540.505 (robust) and 1527.757 (clustered), each reproduced by `test x1 x2 2.f1 3.f1` (c) | — (by hand) | CONVENTIONS 3 | |
| Log-likelihood label | "Log pseudolikelihood" under any robust or clustered fit, unweighted too (−2340.1738 unweighted robust), as `ologit` (d); `mprobit` the same (j) | `logLik()` has no label | CONVENTIONS 5: "Log pseudolikelihood" only with weights | As the other analyses |
| Weights under OIM, probit | `mprobit ... [pweight = w], vce(oim)` **runs** (rc 0), labels the result "Log likelihood", and reports model-based SEs: [Bus]x1 0.0305 against 0.0542 with `vce(robust)` (j). `mlogit` refuses the same request, r(198) | — | Rejected, `weights_se_not_allowed`, for both links | CONVENTIONS 2.3 and 4: the SEs are too small by 44% |
| Pseudo $R^2$ | Shown with weights (0.0163 weighted robust) (d) | — | Shown, with a footnote | CONVENTIONS 4 |
| Null log likelihood | `e(ll_0)` = the closed form $\sum_j W_j\ln(W_j/W)$, weighted too (−6234.41991510837) (d); `mprobit` has no `e(ll_0)` (j) | `multinom(y ~ 1)` | Closed form | |
| AMEs | `margins, dydx(*)` covers every outcome by default: columns `x1:1bn._predict` … `x1:4._predict`; the factor rows are discrete changes; sums across outcomes below $10^{-16}$, weighted and clustered too (e) | `marginaleffects::avg_slopes(multinom)`: one row per term and outcome (`group`), factor contrasts "Middle - Low"; with the default `numderiv = "fdforward"` the SEs are $8.7 \times 10^{-6}$ from Stata's, with `numderiv = "richardson"` $5.9 \times 10^{-9}$ (estimates $5.5 \times 10^{-9}$); sums across outcomes below $10^{-14}$. `avg_slopes(vglm)`: 'Models of class "vglm" are not supported' | Analytic Jacobians | The default step fails the parity rule; the R reference uses Richardson, checked against analytic margins |
| MEMs | `atmeans`, factor indicators at their proportions (e) | `marginaleffects` sets factors to their mode | Factor proportions | Stata's definition, as the other analyses. The formula with numDeriv's Jacobian: estimates $1.1 \times 10^{-8}$ and SEs $6.3 \times 10^{-9}$ from Stata (OIM); $1.4 \times 10^{-8}$, $5.9 \times 10^{-9}$ weighted clustered |
| Predictive margins | `margins f1`: all 12 level × outcome cells (`1bn._predict#1bn.f1`, …) (e) | `avg_predictions(variables = "f")` | Analytic | The formula: $1.7 \times 10^{-9}$ (estimates), $8.8 \times 10^{-10}$ (SEs) from Stata, OIM |
| Relative risk ratios | `rrr`: $e^b$, SE $e^b\,\text{se}$, $z$ and $p$ unchanged (mreldif 0), `_cons` exponentiated with "Note: _cons estimates baseline relative risk for each outcome." (a) | `exp(coef(fit))` | As Stata, the intercept row with a footnote | Agrees with the binary analysis's baseline odds |
| AIC, BIC | `estat ic`: $-2\ell + 2q$, $-2\ell + q\ln n$, $q = 15$ (4710.348, 4794.361, equal to the formula); computed from the pseudo-likelihood under weights without comment (AIC 10925.169) (f) | `AIC(multinom)` uses `edf` | Hidden with weights | CONVENTIONS 4 |
| Test of a predictor | `test x1` (Wald, all equations; the base equation's constraint "dropped"), `lrtest` against the refit; `lrtest` refuses robust fits: "LR test likely invalid for models with robust VCE" (g) | By hand: Wald within $2.6 \times 10^{-9}$ of Stata's (OIM, robust, clustered; x1 on 3 df, f1 on 6 df); LR from two `multinom` fits within $10^{-15}$ | LR under OIM, Wald otherwise | Decision 1 |
| `mlogtest, wald lr` | Per-variable Wald and LR tests, but **only for the continuous predictors** (x1, x2): the factor f1 is left out silently (g) | — | Every term, factors included | |
| Combining outcomes | `mlogtest, combine` (Wald) and `lrcomb` (LR) for every pair; equal to `test` of the slope contrasts (312.109162048 for Bus and Train) and to `lrtest` against `constraints()` (415.737), and to `test [Bus = Train]`, which equates the slopes only (g) | By hand: Wald within $1.3 \times 10^{-9}$; LR from a constrained fit within $7.7 \times 10^{-14}$ | Every pair, LR under OIM, Wald otherwise | Decision 1 |
| Separation | Covariate splits: r(430), estimates posted; empty factor cells: "converged = 1", often with no message (h) | `multinom`: convergence code 0 and no warning in every separated case; `vglm`: "fitted probabilities numerically 0 or 1 occurred" for covariate splits, nothing for empty factor cells (h). `vcov(multinom)` inverts the Hessian with a generalized inverse (tolerance $\sqrt{\varepsilon}$), which drops the direction that cannot be estimated: on the bundled data with every High income row set to Bus, that level's SEs are near zero ($2.4 \times 10^{-10}$ and below), where `solve()` gives 3,378 to 14,940 (R2d of 1.0.0) | Rejected or omitted by the rule of Section 1 | CONVENTIONS 4 |

### The probit in R

**No CRAN package fits this model** (the independent-errors multinomial probit with case-specific variables only, by maximum likelihood). The CRAN database on 2026-10-30 (25,621 packages; `m0_cran_probit.R`, a search of titles and descriptions for "multinomial probit") lists:
- **MNP** 3.1-6 ("Fits the Bayesian multinomial probit model via Markov chain Monte Carlo"), **bayesm** 3.1-7 (Bayesian `rmnpGibbs`), **RprobitB** 2.0.1, **UPG** 0.3.5 and **choicer** 0.2.1 (Bayesian multinomial probit): all Bayesian, all estimating a correlated error covariance;
- **winning** 0.3.0 (win probabilities of a Gaussian race), **catfda** 0.1.0, **factorana** 1.7.1 and **ProbMarg** 1.0.1: not regression fitters for this model;
- **mlogit** 2.0.0 (`probit = TRUE`, not caught by the search's wording): maximum simulated likelihood (GHK) with the error covariance estimated, on data reshaped to long form by `dfidx`. Run on script 28's data with case-specific variables only (`choice ~ 0 | x1 + x2 + f`), it took 1.5 minutes, chose Bus (the alphabetically first alternative) as the base, estimated five covariance parameters with SEs as large as 1.38 (`Train.Train` 1.69, SE 1.38) and reached $\ell = -2332.354$, above the independent model's $-2337.847$ because it is a larger model, identified only by functional form. That is decision 4's reason, seen from R. It cannot be constrained to independent errors.

**The base-R reference prototype** (`m0_r_probit.R`; MD4), at the integrate() rule:
- **Against Stata's `mprobit`,** each `intpoints()` value at the 1e-14 tolerances: coefficients $1.6 \times 10^{-8}$ (15 points), $2.8 \times 10^{-15}$ (30), at most $2.4 \times 10^{-15}$ (60 to 500); SEs $7.5 \times 10^{-9}$ (15), $6.4 \times 10^{-11}$ (30 to 500, the size of `mprobit`'s numerical Hessian); $\ell$ $4.5 \times 10^{-12}$ (15) and at most $1.1 \times 10^{-15}$ (30 to 500). `integrate()`'s $\ell$ at Stata's own estimates equals Stata's within $1.1 \times 10^{-15}$ from 30 points on (Stata's rule is converged), and differs by $4.5 \times 10^{-12}$ at 15.
- **Robust and clustered:** `mprobit`'s 15-point `vce(robust)` and `vce(cluster)` SEs are within $1.5 \times 10^{-8}$ and $1.8 \times 10^{-8}$ of the reference's $n/(n-1)$ and $G/(G-1)$ sandwiches; the gap is the 15-point rule, as for the OIM SEs.
- **Margins:** `margins, dydx(*)` after `mprobit` (15 points, default tolerances) against the AME formula at the reference: estimates $1.3 \times 10^{-8}$, SEs $7.5 \times 10^{-8}$ (`m0_r_probit_margins.R`).
- **The null model:** a probit intercepts-only fit by `integrate()` gives $\ell_0 = -2658.743379803490$, the closed form within $2 \times 10^{-15}$.
- **Gauss–Hermite against `integrate()`, and the stress test:** recommendation 11's row in Section 0.
- **Time:** 0.3 ms per integral, 0.5 s per log likelihood (2,000 integrals), 12.5 s per Newton iteration with the observed information (20,000 integrals); composite Gauss–Legendre 0.72 s and plain Gauss–Hermite (60 nodes) 0.12 s per score and Hessian. The Monte Carlo projection is in MD4.

### Stata equivalents

| Module output | Stata (logit) | Stata (probit) | Notes |
|---|---|---|---|
| Coefficients | `mlogit y x1 x2 i.f1, baseoutcome(#)` | `mprobit y x1 x2 i.f1, baseoutcome(#)` | Stata's default base is the most frequent outcome; set `baseoutcome()` to the module's base (the first category, unless chosen). Module probit coefficients are `mprobit`'s default normalization; `probitparam` is not offered: its coefficients are these divided by $\sqrt2$, and its SEs do not follow that rescaling (MD5) |
| SEs | default, `vce(robust)`, `vce(cluster g)` | the same | |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | the same | |
| Relative risk ratios | `mlogit, rrr` | | |
| AMEs, MEMs, predictive margins | `margins, dydx(*)`, `margins, dydx(*) atmeans`, `margins f1` | the same | Every outcome by default |
| Model test | `e(chi2)` (LR under OIM, Wald otherwise) | `e(chi2)` is **Wald even under OIM**; the module's LR is `2*(e(ll) - ll_0)` with $\ell_0$ the closed form | |
| AIC, BIC | `estat ic` | `estat ic` | Not with weights |
| Tests of each predictor | `test x1`, `testparm i.f1`; `lrtest` against the model without the term; `mlogtest, wald lr` (continuous predictors only) | `test`, `lrtest` | |
| Combining outcomes | `test ([2]x1 = [3]x1) ...` or `test [2 = 3]`; `lrtest` against `constraints()`; `mlogtest, combine lrcomb` | `test`, `lrtest` (`mlogtest` "only works after mlogit") | |

---

## 3. Package structure

- **Files:** `R/mnreg_fit.R` (the estimator, `mnreg_fit()`), with `mnreg_ml.R` (the logit's likelihood, score and information, and the Newton loop for both links), `mnreg_probit.R` (the probit's quadrature rule, likelihood, score, observed information, start and probability derivatives; added at M3p), `mnreg_outcome.R` (the outcome rules, the base outcome, the separation checks), `mnreg_margins.R` (AMEs, MEMs, predictive margins, relative risk ratios) and `mnreg_tests.R` (the model test, the predictor tests, the combination tests). No `jmvcore` dependency (hard rule 6). The Newton loop and the `separation_combination` trigger come from `R/ml_common.R` (`ml_newton()`, `ml_combination_check()`), extended to several equations; the term keys, factor handling, weights and Notices from the existing analyses (CONVENTIONS 8).
- **The shared code changes first, under a guard** (as in ORDINAL_SPEC Section 1, "Estimation"): before any multinomial code is written, every `ols_fit()`, `binreg_fit()` and `ordreg_fit()` result the test suite produces is recorded, and after the change to `ml_common.R` each is `identical()` to its record, the suite passes, and scripts 18, 25 and 26 rerun to byte-identical outputs.
- **jamovi:** `jamovi/mnreg.a.yaml`, `mnreg.r.yaml`, `mnreg.u.yaml` (`compilerMode: tame`) and `R/mnreg.b.R`, using `R/layer_common.R`. `weightsSupport: none`. No JavaScript: the base outcome is a `Level` option bound to the outcome, as binreg's Event level. `mnreg.a.yaml` is version 0.5.0. Version 0.5.0 was not released on its own, so `DESCRIPTION` and `jamovi/0000.yaml` went from 0.4.0 to 0.6.0 at F7 (FRACTIONAL_SPEC), and `mnreg.a.yaml` stays 0.5.0, the version in which its options and results last changed (CLAUDE.md), as `binreg.a.yaml` stays 0.3.0.

### M3 design decisions (the logit estimator, 2026-10-30)

Questions the spec left open, decided by CONVENTIONS and the earlier analyses' precedent:
- **No shared code changed.** `ml_newton()` and `ml_combination_check()` (`R/ml_common.R`) take the stacked coefficients of the $J - 1$ equations as one vector, and C2c reuses `ordreg_c2c()` (`R/ordreg_tests.R`) with every equation's columns as its bound matrix, so neither needed a change and the guard planned above was not needed. The data preparation (`prep_sample()`, `prep_subset()`, `prep_design()`, `collinear_columns()`), the factor-level and margin-row helpers (`binreg_factor_columns()`, `binreg_set_level()`, `binreg_level_rows()`, `ordreg_fill_rows()`, `binreg_delta_table()`, `binreg_odds_ratios()`) and `vcov_rank()` are reused unchanged. The only edit outside the new files is `export(mnreg_fit)` in `NAMESPACE`.
- **The probit link** is rejected with `link_not_available` until M3p (decision 5).
- **The order of the checks:** the outcome's rules; the factor levels whose rows are all one outcome, omitted one at a time until none is left (as `binreg` and `ordreg`), with the categories recounted after each; the empty cells, on the reduced sample; the base; the covariate split; collinearity; the fit; the combination rule; the Hessian check.
- **The covariate split** is reported as complete when any value gives a complete split, and as quasi-complete (with the first tied value) otherwise.
- **C1** is on the probabilities of the outcomes a row does not have ($\ln P_{ij} < \ln 2^{-53}$, $j \ne y_i$), as Section 1 sets out; **C2c** covers every coefficient of every equation, the intercepts included, as the M0 prototype was calibrated.
- **The Hessian check:** after convergence, the smallest eigenvalue of the equilibrated information is computed and returned (`fit$min_eigen`); a value that is not positive rejects the fit as `not_converged` with status "singular". A converged fit always passes, since convergence already requires the equilibrated information's Cholesky factor.
- **A chosen base outcome** that is not a category present is rejected by the estimator (`base_level_not_found`, with `absent = TRUE` when it is a level of the factor without rows); the jamovi layer will fall back to the default with a Notice (M4).
- **The LR tests' restricted fits** (test (a) without the predictor; test (b) with the pair's slopes equal or zero) are fits under $\theta = A\phi$ by `ml_newton()`, started from the projection of the full estimate; one that does not converge leaves its statistic missing with `pred_test_unavailable` or `combine_test_unavailable`. A Wald test whose tested variance lacks full rank is missing with `pred_test_rank` or `combine_test_rank` (the rank rule of the other analyses).
- **The model test with few clusters:** when the clustered variance is not of full rank, the Wald statistic is missing on $\max(\text{rank} - (J - 1), 0)$ df with `wald_unavailable_rank`, which is Stata's df (3 clusters: 0; 5 clusters: 1; script 30).
- **`dep_many_categories`** carries $k$ (the categories) and $q$ (the coefficients) for its message.

### M3p design decisions (the probit, 2026-10-31)

Questions the spec left open, decided by CONVENTIONS and precedent, and the M3p measurements:
- **No shared code changed.** The probit is `R/mnreg_probit.R`; `mnreg_newton()`, the margins and the LR tests' restricted fits take the link, and `mnreg_fit()` chooses the probit's pieces when `link = "probit"`. `link_not_available` is removed. **The logit is unchanged:** 24 logit results recorded from the M3 code (the grid at both bases, the separation cases and the rejections) are `identical()` after the change.
- **The quadrature (MD3):** the 40-node Gauss–Hermite rule by Golub and Welsch's eigenvalue method, computed when the package is built and symmetrized. Each row and outcome's mode $\hat z$ by Newton steps on $\psi'(z) = -z + \sum_m \lambda(z + D_m)$ from $z = 0$, with $\lambda = \phi/\Phi$: $\psi'$ is convex and decreasing ($\lambda$ is), so after the first step the iterates rise monotonically to the root; stopped when every step is at most $10^{-12}(1 + |z|)$, at most 100 steps. $\hat s = (-\psi''(\hat z))^{-1/2}$. $\lambda(u)$ is $\exp(\ln\phi - \ln\Phi)$, reusing the integrand's $\ln\Phi$, except below $u = -8$, where the continued fraction of the Mills ratio (60 terms) avoids the cancellation of the two logarithms (it agrees with them within $9.4 \times 10^{-14}$ on $[-37, -8]$, where both are accurate).
- **The nodes and the derivatives** (the owner's question at M3p): **the nodes are held fixed within an iteration.** Each evaluation (one Newton iteration) places its nodes at its own $\theta$; the score and the observed information are the exact first and second derivatives of that evaluation's quadrature sum, and the dependence of $\hat z$ and $\hat s$ on $\theta$ is not differentiated. Its effect is the derivative of the quadrature error with respect to the centre and scale, of the order of the error itself. Because every evaluation places its nodes afresh, the log likelihood is a function of $\theta$ alone, which the step-halving and C2a need.
- **The derivative check** (`test-mnreg-probit.R`): the analytic score and observed information against Richardson extrapolation of central differences (steps $h, h/2, h/4, h/8$, $h = 10^{-3}\max(|\theta_p|, 0.1)$), of the log likelihood and of the score, with the nodes held fixed and with the nodes placed afresh at each $\theta$; the score away from the MLE (the MLE plus half a standard error, alternating in sign), where it is not zero; the information at the MLE and there. Largest differences, relative to the largest entry and (in brackets) elementwise over the entries not structurally zero:

  | Data | Score, fixed nodes | Score, nodes afresh | Information, fixed nodes | Information, nodes afresh | Fixed against afresh (score; information) |
  |---|---|---|---|---|---|
  | Bundled ($n = 2{,}000$) | $3.1 \times 10^{-10}$ [$3.0 \times 10^{-9}$] | $3.1 \times 10^{-10}$ [$3.0 \times 10^{-9}$] | $7.0 \times 10^{-13}$ [$1.8 \times 10^{-10}$] | $6.7 \times 10^{-13}$ [$2.7 \times 10^{-10}$] | $1.7 \times 10^{-10}$; $3.8 \times 10^{-13}$ |
  | x_pb (a covariate separating Bus from Car) | $3.1 \times 10^{-10}$ [$1.2 \times 10^{-9}$] | $3.1 \times 10^{-10}$ [$1.2 \times 10^{-9}$] | $9.6 \times 10^{-13}$ [$4.8 \times 10^{-10}$] | $1.0 \times 10^{-12}$ [$6.6 \times 10^{-10}$] | $3.6 \times 10^{-13}$; $4.0 \times 10^{-13}$ |
  | nc1 (one row at a probability of numerically 1) | $3.2 \times 10^{-10}$ [$3.1 \times 10^{-9}$] | $3.2 \times 10^{-10}$ [$3.1 \times 10^{-9}$] | $6.8 \times 10^{-13}$ [$8.0 \times 10^{-11}$] | $8.6 \times 10^{-13}$ [$9.1 \times 10^{-11}$] | $6.7 \times 10^{-15}$; $4.1 \times 10^{-13}$ |

  Every entry is below the required $10^{-8}$. The score's differences are the rounding of finite differences of a log likelihood of about 2,350, the same with either choice of nodes.
- **The quadrature against `integrate()`** (test 7, at the probit MLE on the bundled data, every row and outcome, 8,000 integrals): $|\Delta\ln P| \le 2.7 \times 10^{-15}$; the probabilities sum to 1 within $1.4 \times 10^{-15}$; the derivative integrals divided by $P$ within $1.8 \times 10^{-14}$. On a stress set of 400 rows with $\ln P$ from $-191.7$ to $-10.9$ ($P$ down to $10^{-83}$): $2.8 \times 10^{-14}$ in $\ln P$ and $3.7 \times 10^{-13}$ in the derivative integrals divided by $P$ (whose values reach about 400). MD3's budget ($10^{-12}$ in $\ln P$, $10^{-10}$ relative to $P$) holds with two orders of magnitude to spare.
- **The start:** the null probit's intercepts, by `ml_newton()` on the $J$ rows of the intercept weighted by $W_j$, from $\sqrt6/\pi$ times the logit's null intercepts (Section 1, "Estimation"); the scaled logit intercepts if those steps did not converge (not seen).
- **The fit statistics against Stata:** `mprobit`'s `e(chi2)` is Wald even under OIM, and it stores no `e(ll_0)` or `e(r2_p)`. So under OIM the module's LR model test is compared with script 31's `lr_model` ($2(\ell - \ell_0)$, $\ell_0$ from Stata's constant-only fit), and McFadden's $R^2$ with `r2_mcfadden`.
- **Relative risk ratios:** `rrr` is `NULL` for the probit.
- **The Hessian check at every fit,** as for the logit: every probit grid fit has a positive smallest eigenvalue of the equilibrated information (0.107 unweighted, 0.101 weighted).
- **The separation rule, re-verified with the probit's values** (the pre-fit checks are the logit's; each rule's value with every pre-fit check switched off, by the package's code):

  | Case | Theory | Status | C1 rows (smallest $\ln P$) | C2a rise | C2b ($\kappa_{\max}$) | C2c min | After-fit rule | Verdict |
  |---|---|---|---|---|---|---|---|---|
  | x_rest | infinite | converged (57 steps) | 2,000 ($-2.4 \times 10^6$) | 0 | no ($3.2 \times 10^5$) | $2.4 \times 10^{-23}$ | reject | `separation_split` |
  | x_restq | infinite | converged (67) | 2,000 ($-1.4 \times 10^{12}$) | 0 | no ($1.9 \times 10^{11}$) | $2.9 \times 10^{-27}$ | reject | `separation_split_quasi` |
  | x_block | infinite | singular | 1,993 ($-1.6 \times 10^6$) | — | yes ($4.8 \times 10^{16}$) | 0.064 | reject | `separation_split` |
  | f_one | infinite | converged (47) | 40 ($-71.6$) | 0 | no (25) | $1.5 \times 10^{-21}$ | reject | level and its rows omitted |
  | f_never | infinite | converged (47) | 120 ($-67.5$) | 0 | no (27) | $2.4 \times 10^{-21}$ | reject | `level_outcome_empty` |
  | f_nobase | infinite | singular | 120 ($-48.4$) | — | yes | 0.19 | reject | `level_outcome_empty` |
  | f_refnw | infinite | singular | 706 ($-62.7$) | — | yes | 0.16 | reject | `level_outcome_empty` |
  | f_single | infinite | converged (43) | 1 ($-47.9$) | 0 | no (25) | $7.3 \times 10^{-20}$ | reject | level and its row omitted |
  | comb | infinite | converged (57) | 2,000 ($-9.1 \times 10^6$) | 0 | no ($3.2 \times 10^4$) | $7.4 \times 10^{-26}$ | reject | `separation_combination` |
  | x_pb | finite | converged (6) | 0 ($-12.8$) | $< 0$ | no (157) | 0.18 | pass | fitted |
  | x_pn | finite | converged (6) | 0 ($-14.3$) | $< 0$ | no (87) | 0.11 | pass | fitted |
  | f_rare | finite | converged (6) | 0 ($-7.8$) | 0 | no (26) | 0.043 | pass | fitted |
  | cpair | finite | converged (6) | 0 ($-24.7$) | 0 | no (43) | 0.17 | pass | fitted |
  | nc1 | finite | converged (6) | 1 ($-5{,}099$) | $< 0$ | no (70) | 0.011 | pass | fitted |
  | nc2 | finite | converged (6) | 1 ($-5{,}099$) | $< 0$ | no (70) | 0.011 | pass | fitted |

  **No case is misclassified, and C1's threshold and C2c's limit are unchanged.** Unlike the logit's, the probit's Newton steps end "converged" in six of the nine infinite cases, as `mprobit` reports converged = 1 for x_rest, f_never, f_single and comb. Along a separating direction the probit's log likelihood approaches its supremum like $\ln\Phi(t) \approx -t^2/2$, so the steps and the score fall below the convergence thresholds while the coefficients are large. C2a and C2b do not fire there, and **C2c decides**, at $7.3 \times 10^{-20}$ or less, against 0.011 for the finite cases (nc1): the limit of $10^{-10}$ has ten orders of magnitude below it and eight above. C1 holds in every infinite case, including f_single's one row at $\ln P = -47.9 < \ln 2^{-53} = -36.7$, which the logit's after-fit rule missed. It holds in nc1 and nc2 too, whose x1 = 200 row puts its other outcomes at $\ln P = -5{,}099$, but C2 does not hold there.
- **Fit time (MD3's acceptance criterion):** whole `mnreg_fit()` calls (estimation, the separation checks, margins and both tests), elapsed seconds, one R process on this machine (Intel Core i9-13900F), nothing else running.
  - The bundled data ($n = 2{,}000$, $J = 4$), median of 10 fits: **OIM 7.8 s, clustered 3.4 s, weighted clustered 3.4 s** (robust and weighted robust 3.4 s; OIM with weights is rejected, `weights_se_not_allowed`). Newton–Raphson alone takes 0.66 s. Under OIM the nine LR tests' restricted fits take more than half the time; otherwise the margins and C2a's 20 evaluations along the last direction take most of it.
  - Scaling, on simulated probit data (40 clusters; median of 5 fits; OIM, clustered, weighted clustered): $n = 1{,}000$, $J = 4$: 3.6, 1.6, 1.6 s; $n = 2{,}000$, $J = 4$: 7.1, 3.2, 3.3 s; $n = 5{,}000$, $J = 4$: 18.5, 8.3, 8.3 s; $n = 2{,}000$, $J = 3$: 3.8, 1.9, 2.0 s; $n = 2{,}000$, $J = 6$: 20.4, 7.0, 7.0 s. The time is linear in $n$. In $J$ it grows faster than linearly under OIM, where test (b) has $J(J - 1)/2$ restricted fits.
- **The other link in each design** (Section 4 has both links in each design). **The logit under design B** was run after M3p as script 35b (Section 4, "Monte Carlo"). **The probit under design A is not run** (owner decision, 2026-10-31): the probit's agreement with the reference is already shown on the grid, the edge cases and design B, and its coverage under design A's logit data would be meaningless, because the probit's pseudo-true values there are unknown.

### M4 design decisions (the jamovi layer, 2026-10-31)

The Stage A report was approved with these decisions (owner, 2026-10-31); the as-built text of every footnote, Notice and rejection is in `tests/testthat/test-mnreg-headless.R`, word for word, and supersedes the M1 drafts in the subsections below:
1. **Computation on demand:** `mnreg_fit()` takes `ame`, `mem`, `predMargins`, `predTests`, `combineTests` and `rrr` (each `TRUE` by default); the layer passes its checkboxes, so test (a)'s and test (b)'s restricted fits, the margins and the relative risk ratios run only when their table is on, and a table not computed is `NULL`. **Guard:** with the defaults, 27 results recorded from the M3p code (both links: the grid, edge fits and four rejections; `tests/testthat/fixtures/mnreg_m3p_fits.hex`, from commit 6081081) are `identical()` to the new code's (`test-mnreg-ondemand.R`).
2. **The independence footnote** on both test tables under model-based and robust SEs, with the robust form's first sentence "Robust standard errors allow for unequal variances but not for grouped observations."
3. **Footnotes (a), (b) and (c) as drafted;** the relative risk ratio note reads "Relative risk ratios, exp(coefficient): the factor by which a one-unit increase multiplies the ratio of the outcome's probability to {b}'s."
4. **Separate logit and probit base notes.**
5. **No `categories_alphabetical` in mnreg** (a nominal outcome has no natural order); `categories_by_code` with the new wording.
6. **No Factors hint** in the quasi-complete split rejection.
7. **`clearWith`:** only Coefficients and Relative Risk Ratios list `baseLevel`; `ciWidth` only the tables with intervals.
8. **A numeric outcome ignores `baseLevel` silently,** as binreg ignores `eventLevel`; the base footnote begins "Base outcome: {b} (the default; to choose another, set {dep} to Nominal and choose it in Base outcome)."
9. **`not_converged` with status "singular":** "The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict the outcome perfectly, or are nearly collinear."
10. **One "Outcomes" column** in Tests for Combining Outcomes ("Car and Bus").
11. **The cluster footnote on Model Fit's Wald test** as well, in the singular ("the clustered test").
12. **Both collapse boxes collapsed.**

**Warm starts** (owner's M4 question): the LR tests' restricted fits already started, since M3, from the full estimate projected onto the constraint (`qr.solve(A, theta)`, now named `mnreg_restricted_start()`): the tested coefficients zero for test (a); the pair's slopes at their average, or the other outcome's slopes zero with the base, for test (b), every other coefficient as estimated (`test-mnreg-ondemand.R`). On the bundled data the warm start takes 3 Newton steps (probit) or 4 (logit) where a cold start from the null model takes 5, to the same log likelihood. Nothing was added, so no statistic changes; to show it, with the new code scripts 34 and 35b were rerun in full and their output files are byte-identical, and script 35's first 16 replications (on 16 workers) reproduce its committed indicator, test and fit rows exactly. Script 33 compares the two reference sets only, which no package change touches; the package's parity tests against both pass.

**Built as Stage A planned,** with these details the tools fixed:
- `mnreg.a.yaml` is version 0.5.0 while `DESCRIPTION` and `0000.yaml` stay 0.4.0 until M7, as `ordreg.a.yaml` was 0.4.0 at O4. The module descriptions in `DESCRIPTION` and `0000.yaml` are release text and are updated at M7. The Data Library entry in `0000.yaml` is hand-written, as at O4; the compiler keeps it and rewraps it.
- The outcome's code order reuses `ordreg_layer_outcome()` (R/ordreg.b.R) unchanged; its `alphabetical` flag is not read (decision 5).
- A chosen base with no rows: `mnreg_fit()` rejects it (`base_level_not_found`, before any fitting) and the layer refits with the default, with the INFO Notice.
- Headless, a non-numeric covariate is refused by jmvcore's own option check ("Argument 'covs' requires a numeric variable …") before the layer's `cov_not_numeric` text, as in binreg; in jamovi the box admits numeric variables only.
- Test (b)'s row keys are `pair:<a>:<b>` (category indices).

**Fit time with the layer** (the probit, `mnreg()` headless, median of 5; default settings = AMEs and test (a); everything on = also MEMs, predictive margins and test (b)): $J = 4$ (bundled data): OIM 4.8 s and 9.0 s, clustered 3.1 s and 4.0 s; $J = 6$ ($n = 2{,}000$, simulated): OIM 8.5 s and 23.7 s, clustered 6.0 s and 8.0 s. The estimator alone is 0.1 to 0.8 s faster. The Stage A prototype measured 5.2 s and 9.7 s, 3.4 s and 4.3 s, 9.3 s and 26.1 s, and 6.4 s and 7.9 s for the same cases.

**Build** (2026-10-31): `jmvtools::install()` into jamovi 2.7.41; the installed `DESCRIPTION`'s `Built:` stamp changed from 2026-10-30 22:17:43 UTC to 2026-10-31 21:05:33 UTC, and, after the source was rebuilt with two characters written as escapes again (the ASCII guard), to 21:27:05 UTC (hard rule 2); the `.jmo` has 35 entries, the only package under `R/` is raidermetrics, no development file is inside, and `sim_multinomial.omv` is byte-identical to `data/sim_multinomial.omv` (SHA-256 7e2f5ab3fcdd3a2b…) in both places it appears (hard rule 7).

### Options (`mnreg.a.yaml`)

| Option | Type | Notes |
|---|---|---|
| `dep` | Variable | numeric or factor; `default: null` |
| `baseLevel` | Level | `variable: (dep)`, `allowNone: true`; None means the default base, the first category present (decision 3); written as `NULL` by `.sourcifyOption()`, as binreg's `eventLevel` (recommendation 9) |
| `covs` | Variables | numeric |
| `factors` | Variables | factor |
| `link` | List | `logit` (default), `probit` |
| `seType` | List | `oim` (default), `robust`, `cluster` |
| `cluster` | Variable | `default: null` |
| `weights` | Variable | probability weights, `default: null` |
| `ci`, `ciWidth` | Bool, Number | default true, 95 (50 to 99.9) |
| `rrr` | Bool | "Relative risk ratios (logit only)"; default false |
| `ame`, `mem`, `predMargins` | Bool | default true, false, false |
| `predTests` | Bool | "Tests of each predictor across outcomes"; default true (MD6) |
| `combineTests` | Bool | "Tests for combining outcomes"; default false |

### User interface (`mnreg.u.yaml`, `compilerMode: tame`)

```
+------------------------------------------------------------------+
|  [variables]          ->  Dependent Variable [          ]        |
|                           Base outcome: [ None (first category) v]|
|                       ->  Covariates         [          ]        |
|                       ->  Factors            [          ]        |
|                       ->  Cluster Variable (Clustered SEs only)  |
|                       ->  Probability Weights (Robust and        |
|                           Clustered SEs only)                    |
|  Link:  (o) Logit  ( ) Probit                                    |
|  Standard Errors: (o) Model-based (OIM) ( ) Robust ( ) Clustered |
|  [x] Confidence interval  Confidence level [95] %   (ci)         |
|  [ ] Relative risk ratios (logit only)       (link:logit)        |
|  > Marginal Effects                                              |
|      [x] Average marginal effects                                |
|      [ ] Marginal effects at the means                           |
|      [ ] Predictive margins by factor level                      |
|  > Tests                                                         |
|      [x] Tests of each predictor across outcomes                 |
|      [ ] Tests for combining outcomes                            |
+------------------------------------------------------------------+
```

- **Base outcome** is a `LevelSelector` under the Dependent Variable box, as binreg's Event level, with None meaning the default.
- The variable boxes carry the "(Clustered SEs only)" and "(Robust and Clustered SEs only)" labels, because an `enable:` rule has no effect on a `VariablesListBox` (CLAUDE.md, "jamovi decisions"). Relative risk ratios use `enable: (link:logit)`.

### Results (`mnreg.r.yaml`)

1. **Model Fit:** N, Log likelihood (Log pseudolikelihood with weights), Pseudo $R^2$, LR or Wald $\chi^2$, df, $p$, AIC and BIC (hidden with weights), Clusters (`seType:cluster`).
2. **Coefficients:** Outcome (`combineBelow`; each non-base outcome), Term, Estimate, SE, $z$, $p$, CI (`ci`). Rows by outcome, then term in the user's order (covariates, then factors, each in box order), the intercept first. Row key `<outcome>|<term key>`.
3. **Relative Risk Ratios** (`rrr && link:logit`): as Coefficients, transformed; the intercept row is the baseline relative risk.
4. **Average Marginal Effects** (`ame`) and **Marginal Effects at the Means** (`mem`): Term (`combineBelow`), Outcome (every outcome, the base included), Effect, SE, $z$, $p$, CI; rows by term, then outcome.
5. **Predictive Margins** (`predMargins`): Factor and Level (`combineBelow`), Outcome, Predicted probability, SE, CI.
6. **Tests of Each Predictor Across Outcomes** (`predTests`): Term, $\chi^2$, df, $p$; titled "Likelihood-ratio tests" or "Wald tests" by the rule.
7. **Tests for Combining Outcomes** (`combineTests`): Outcomes ("Bus and Train"), $\chi^2$, df, $p$; every pair.

`.init()` builds each table's rows from the outcome's levels and the factors' levels, with zero rows (CLAUDE.md, "R code"). With a numeric outcome the categories are unknown there, so `.run()` rebuilds a table (`deleteRows()`) whenever its keys differ from the fit's: a numeric outcome, an empty category, a dropped level, a chosen base.

**Footnotes** (draft wording; checked word for word in the headless tests at M4; *the as-built wording in `tests/testthat/test-mnreg-headless.R` supersedes it, Section 3, "M4 design decisions"*):

| Table | Footnote |
|---|---|
| Every table with SEs | the SE type, as in the other analyses |
| Coefficients | "Base outcome: {b}. Each coefficient compares its outcome with {b}: a positive coefficient makes the outcome more likely relative to {b}." with "(the default; choose another in Base outcome)" when the default applies; the reference levels; the probit's "Errors of each outcome's latent utility are independent standard normal." |
| Model Fit | "LR test against a model with intercepts only, on {df} degrees of freedom." or the Wald form; the weighted notes as in the other analyses |
| Relative Risk Ratios | "exp(coefficient): the factor by which a one-unit increase multiplies the probability of the outcome relative to {b}. The intercept row is the baseline relative risk." |
| Effects | "Effects on the probability of each outcome. Each term's effects sum to zero across the outcomes, because the probabilities sum to one. Delta-method standard errors." with the factor-level and evaluation-point notes of the ordered analysis |
| Tests of Each Predictor | "LR test that all of the term's coefficients are zero in every equation (the model against the model without the term)." or "Wald test that all of the term's coefficients are zero in every equation, using the selected standard errors." with the independence note of the ordered analysis under LR |
| Tests for Combining Outcomes | "Test that the two outcomes have the same coefficients apart from their intercepts, so that they could be combined into one category. With the base outcome, the test is that the other outcome's coefficients are all zero." with the LR/Wald sentence |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W20.

### Rejections and Notices

Every Notice and rejection names the outcome as '{dep}' and is in plain American English with no software named (CONVENTIONS 5). Draft wording (*the as-built wording in `tests/testthat/test-mnreg-headless.R` supersedes it, Section 3, "M4 design decisions"*):

| Code | Kind | Message |
|---|---|---|
| `dep_two_categories` | Rejection | "The dependent variable '{dep}' has only two categories in the rows used. Use Binary Regression (Logit/Probit) for an outcome with two categories." |
| `dep_constant` | Rejection | "The dependent variable '{dep}' takes only one value in the rows used, so the model cannot be estimated." |
| `dep_categories_after_levels` | Rejection (R3, N5) | "After leaving out {f} = {level}, whose rows are all '{category}', only two categories of '{dep}' remain ({a}, {b}), so the model cannot be estimated." (and its forms for one category left and for several levels). Added at R3 of 1.0.0: after factor levels are left out, too few categories had given `dep_two_categories`, which named neither the levels nor the reason and pointed to Binary Regression |
| `dep_not_categorical` | Rejection | "The dependent variable '{dep}' must be numeric, or a Nominal or Ordinal variable." |
| `dep_many_categories` | WARNING (more than 10 categories) | "'{dep}' has {k} categories, so the model has {q} coefficients. If '{dep}' is a measurement rather than a set of categories, Linear Regression may be more suitable." |
| `dep_too_many_categories` | Rejection (more than 30 categories) | "'{dep}' has {k} categories, more than the 30 a multinomial model allows here. Combine categories, or if '{dep}' is a measurement, use Linear Regression." |
| `categories_by_code`, `categories_alphabetical` | INFO | the ordered analysis's wording, with "categories" and the default base named. *Superseded at M4: `categories_alphabetical` is not used in mnreg (Section 3, "M4 design decisions", 5)* |
| `base_level_stale` | INFO | "'{c}' is not a category of '{dep}', so the default base outcome, '{b}', is used." |
| `base_level_absent` | INFO | "'{c}' has no observations in the rows used, so it cannot be the base outcome; the default base outcome, '{b}', is used." |
| `empty_category` | INFO | "Category '{c}' of '{dep}' has no observations in the rows used, so it was left out." (plural as in the ordered analysis) |
| `level_predicts_outcome` | WARNING | "{f} = {level} predicts the outcome perfectly: all {n} of its rows are '{c}'. The level and its rows were left out." (one row: "its only row is '{c}'. The level and its row were left out.") |
| `level_outcome_empty` | Rejection (MD2) | "{f} = {level} has no rows with outcome '{c}', so its coefficients would be infinite and the model cannot be estimated. Merge {level} with another level of {f}, or merge '{c}' with another category of '{dep}'." Several outcomes: "…has no rows with outcomes 'a' or 'b', …"; several levels: one sentence per level |
| `separation_split` | Rejection | "{x} predicts the outcome perfectly: its values for {S} are all less than its values for {T}. Its coefficients would be infinite, so the model cannot be estimated. Remove {x}." ({S}, {T} list the outcome categories) |
| `separation_split_quasi` | Rejection | "{x} predicts the outcome perfectly except at {x} = {value}: apart from rows at that value, its values for {S} are all less than its values for {T}. Its coefficients would be infinite, so the model cannot be estimated. Remove {x}, or, if it is a 0/1 indicator, move it to Factors." |
| `separation_combination` | Rejection | the binary and ordered analyses' wording: "A combination of the predictors predicts the outcome perfectly for {n} rows (their predicted probabilities are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors." |
| `not_converged` | Rejection | as in the other analyses |
| `weights_se_not_allowed` | Rejection | "Probability weights require Robust or Clustered standard errors." |
| `combine_test_rank`, `pred_test_rank` | Footnote | "The test is not available: with {G} clusters the clustered variance matrix of the tested coefficients has rank {r}, less than the {q} coefficients tested." (robust: "…is not of full rank.") |
| As in `binreg` and `ordreg` | | `rows_dropped`, `negative_weights_dropped`, `zero_weights_dropped`, `collinear_omitted`, `levels_absent`, `reference_changed`, `factor_single_level`, `few_clusters`, the unused cluster variable, `data_weights_ignored`, `no_slopes`, `wald_unavailable_rank`, `cov_not_numeric`, `no_rows`, `too_few_observations`, `cluster_missing`, `too_few_clusters`, `variable_repeated`, `bad_argument` |

The estimator returns codes and data (the variable, the level, the outcome sets, the value, the row counts); the text is set in the jamovi layer (hard rule 6).

---

## 4. Validation pipeline (`validation/`)

This section follows CONVENTIONS 7.

| Script | Purpose |
|---|---|
| `28_stata_multinomial_behavior.do` | Done (M0, 2026-10-30). Exploratory. Writes only to `validation/output/` |
| `29_simulate_multinomial.R` | Writes `validation/data/sim_multinomial.{csv,dta}` and `data/sim_multinomial.omv` (bundled) |
| `30_stata_multinomial_edge.do` | The edge cases of Section 5, test 4, with script 21's machinery (`rc`, `last_line`, `posted_after_error`, r() saved before reading): `validation/reference/stata_mnreg_edge_behavior.dta`, written once without replace |
| `30b_r_multinomial_edge.R` | The R references for script 30's cases that Stata fits to an identified estimate, both links (the logit by `vglm`, the probit by MD4's integrate() reference), each converged with a standardized gradient below $10^{-9}$: `validation/reference/r_mnreg_edge_{logit,probit}.rds` (written 2026-11-01) |
| `31_stata_multinomial_reference.do` | The Stata references, `validation/reference/stata_mnreg_<family>.dta`, after owner review |
| `32_r_multinomial_reference.R` | The R references, `validation/reference/r_mnreg_<link>_<case>.rds` |
| `33_compare_multinomial_references.R` | Stata against R under the decision rule |
| `34_coverage_mc_multinomial.R` | Monte Carlo design A (clustered logit DGP, with the weighted variant) |
| `35_mc_multinomial_probit.R` | Monte Carlo design B (independent-errors probit DGP) |
| `35b_mc_multinomial_logit_b.R` | The logit on design B's data: the two tests' agreement and size (added after M3p) |

With `RAIDERMETRICS_REF_DIR` set, every script of the pipeline writes all its outputs to that folder (since 2026-11-02; before, only the references did: Section 4, "Rerunning the pipeline (2026-11-02)"); do-files 30 and 31 stop while their output exists.

**The R validation library.** Scripts 29 to 35 use `nnet` (a recommended package, from R's own library, whose version the namespace check prints), and VGAM 1.1-14, sandwich 3.1-3, marginaleffects 1.0.0, numDeriv 2016.8-1.1, haven 2.5.5 and jmvReadWrite 0.4.14, all already pinned in `validation/r_validation_packages.csv`. No new package is needed: mlogit, dfidx, MNP and bayesm were used in M0 only, from a scratch library, and are not references. Each script calls `validation_lib_use()` and ends with `validation_lib_check()`, the loaded-namespace check. Should M2 need another package, it is added to the manifest at a pinned version from the same snapshot before the script is run.

### Simulated data (`29_simulate_multinomial.R`)

- **Predictors:** the x1, x2, f1, cluster_id and w of `sim_ols_pw`, unchanged and in the same row order (2,000 rows, 40 clusters).
- **The outcome, drawn from a multinomial logit with the cluster copula** of the binary Monte Carlo (script 18), as in script 28:
  - $U_i = \Phi(\sqrt\rho\,a_g + \sqrt{1-\rho}\,e_i)$, $\rho = 0.3$, $a_g$ (one per cluster, drawn first) and $e_i$ standard normal. Each $U_i$ is exactly uniform, so the marginal model is exactly the multinomial logit; rows are correlated within clusters, so clustered and unclustered SEs differ.
  - $y_i = j$ when $\sum_{m < j} P_{im} < U_i \le \sum_{m \le j} P_{im}$, so $P(y_i = j \mid x_i) = P_{ij}$ exactly, whatever the order of the categories.
  - The slopes of script 28's design (Bus: x1 0.50, x2 −0.40, Middle 0.30, High 0.60; Train: −0.30, 0.50, 0.50, −0.40; Walk: 0.80, 0.30, −0.30, 0.40; Car the base). The intercepts are solved before any draw so that the mean probabilities are 0.40, 0.25, 0.20 and 0.15 (script 28: −0.94453718, −0.96961716, −1.12634373).
- **Columns:** `mode`, Nominal, labeled Car, Bus, Train and Walk, in that order; `mode_code`, the codes 1 to 4 (Integer, Nominal); x1, x2, f1, cluster_id, w. Written with jmvReadWrite, as script 20 writes `sim_ordinal.omv`; read back and the measure types and level order checked.
- **Seed blocks** (new; written into the script before any draw):
  - `sim_multinomial`: the first seed from **31261027** upward (at most 31261100) at which every coefficient of the multinomial logit fit (15) lies within 2 SD of its design mean; the design means and SDs from 300 redraws with seeds **32261027 + r**, r = 1 to 300.
  - Monte Carlo design A: **33261027 + r**; design B: **34261027 + r**; r = 1 to 500.
  - Design A's size part (script 34, added at M3p): **33761027 + r**, r = 1 to 500, for the null covariate x3 alone; it lies between design A's and design B's blocks and overlaps no other.
  - Design A's row-level null (script 34, added after M3p): **33861027 + r**, r = 1 to 500, for x4 alone; it lies between x3's block and design B's and overlaps no other. Script 35b draws no new numbers: it uses design B's seeds.
  - Stata, script 28 (Stata's own generator): 35261027, 35261028 and 35261029. Scripts 30 and 31 use **35261030** upward.
  - **The existing blocks,** none overlapped: R 20261027 and 20261027 + r (scripts 00, 04, 11; r ≤ 500), 21261027 and 21261027 + r (07, 11), 22261027 + r (18), 23261027 to 23261100 (14; it chose 23261028), 24261027 + r (14; r ≤ 300), 25261027 + r and 26261027 + r (25, 26; r ≤ 500), 27261027 to 27261100 and 29261027 to 29261100 (20), 28261027 + r and 30261027 + r (20; r ≤ 300); the tests' `set.seed(1)` and `set.seed(20261027)`; Stata 20261027 (06, 12, 15), 20261029 and 20261030 (19). The largest existing seed is 30261327; every new R seed is above 31261026 and below 35261027, and the new Stata seeds lie above every Stata seed in use. Script 29 asserts that no seed it uses falls in a listed range, as script 20 does.
  - **The tests are not part of the rule.** The script reports the two tests on the drawn data (each predictor across equations; every pair of outcomes for combining), for information.
- **Diagnostics reported:** the category shares overall and by f1, the observations per category in each cluster (min and max, and the clusters lacking a category, which are harmless: clusters enter only through the clustered sandwich, whose rank, at most $G - 1 = 39$, exceeds the 15 coefficients; corrected at M2, where the M1 draft's requirement that every cluster have every category was found to be unfounded), and the MD5 of `data/sim_ols.omv`, which must be unchanged.

### The reference grid

- **Stata (`31`):** each fit at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`, for both links × OIM, robust, clustered, weighted robust and weighted clustered, with the default base (Car) and again with base Train (`baseoutcome(3)`) for the logit OIM and clustered cases and the probit OIM case:
  - logit: `mlogit`; probit: per MD4 (Section 0);
  - for each: the coefficients, $\hat V$, `e()`, relative risk ratios (logit), AMEs (`margins, dydx(*)`), MEMs (`atmeans`) and predictive margins (`margins f1`) for every outcome, `estat ic`;
  - at the default base only (neither test depends on the base): the predictor tests (Wald: `test` under every SE type; LR, under OIM only: `lrtest` against the refit without the term on the same rows) and the combination tests for every pair (Wald: `test` of the slope contrasts under every SE type; LR, under OIM only: `lrtest` against the fit with `constraints()`). Script 31 uses Stata's own commands only and runs no `mlogtest`; SPost13's `mlogtest, wald lr`, `combine` and `lrcomb` were compared with `test` and `lrtest` once, by script 28 on the logit under each SE type (Section 0, M0 g);
  - files `stata_mnreg_<family>.dta` (coef, vcov, fit, rrr, ame, mem, pm, ic, ptest, ctest), long form as in the other analyses; term names `<outcome>:x1`, `<outcome>:2.f1`, `<outcome>:_cons`; margins `<term>:out<m>`.
- **R (`32`):** the logit from `nnet::multinom` at `maxit = 10000, reltol = 1e-16, abstol = 1e-300` (Section 2), polished by Newton steps with the analytic information until $g'H^{-1}g < 10^{-24}$, and checked against `VGAM::vglm(multinomial(refLevel = 1))` at `epsilon = 1e-14`; the sandwich by hand from the analytic scores, with $n/(n-1)$ and $G/(G-1)$; AMEs and predictive margins from `marginaleffects` with `numderiv = "richardson"` checked against analytic ones; MEMs and the tests by hand. The probit by the reference of MD4.
- **Convergence:** every reference converged below $10^{-8}$ relative (CONVENTIONS 3): gradient below $10^{-10}$ in every element, and for the probit, quadrature error below $10^{-8}$ relative in every compared quantity, shown by recomputing each with `integrate()` at `rel.tol = 1e-12` (MD4).

### Decision rules

CONVENTIONS 7, unchanged: a relative difference of $10^{-6}$, an absolute $10^{-8}$ for references below $10^{-6}$ in magnitude, and $10^{-10}$ for $p$-values; exact agreement for N, G, df, the categories, the base, the omitted terms and the dropped levels. Every failure stops work, and the reference files are never edited (hard rule 1).

### Monte Carlo (`34_coverage_mc_multinomial.R`, `35_mc_multinomial_probit.R`)

On the ordered analysis's pattern (ORDINAL_SPEC Section 4, "Monte Carlo"):
- **Each replication:** a new design from script 00's process (40 clusters of unequal size, x2 with a cluster component), $w = 1/\pi$ as in script 07, then the outcome by the copula with $\rho = 0.3$.
- **Design A, the clustered multinomial logit** (seeds 33261027 + r): the slopes and intercepts of `sim_multinomial`. Fits: the logit × OIM, robust, clustered, weighted robust and weighted clustered (5 fits; the probit under design A is not run, M3p). Intervals: the 15 coefficients and the 16 AMEs (4 terms × 4 outcomes): $31 \times 5 \times 500 = 77{,}500$ indicators.
- **Design A's size part for the logit** (added at M3p at the owner's request; design A's fits, seeds and outputs unchanged, and its five output files byte-identical after the rerun): in each replication a null covariate $x_3 = c_{3g} + e_3$ (a standard normal cluster component and standard normal noise, on x2's scale) from seed 33761027 + r, with true coefficient zero in every equation; the logit with x1, x2, f1 and x3 by both implementations for the five SE types, and test (a) on x3 (3 df): LR under OIM without weights, Wald otherwise. **Result (2026-10-31, 500 replications):** the package's and the reference's statistics agree in all 2,500 fits (largest relative difference $1.4 \times 10^{-11}$), with no failed or rejected fit. The 5% rejection rates (reported only), identical for both implementations: OIM (LR) 0.506, robust 0.506, clustered 0.122 ($W/3$ against $F(3, 39)$: 0.102), weighted robust 0.462, weighted clustered 0.134 ($F$: 0.110). OIM and robust SEs ignore the within-cluster correlation that x3's cluster component shares with the outcome's copula, so their tests reject about half the time; the clustered tests are near nominal, a little above it with 40 clusters, as is usual for the cluster-robust Wald test. Output `34_coverage_mc_multinomial_size.csv`.
- **Design A's row-level null for the logit** (added after M3p at the owner's request; everything else in script 34, its seeds and its outputs unchanged, and its six earlier output files byte-identical after the rerun): in each replication, after x3's part, $x_4$, standard normal noise with no cluster component, from seed 33861027 + r, with true coefficient zero in every equation; the logit with x1, x2, f1 and x4 by both implementations for the five SE types, and test (a) on x4 (3 df), as for x3. **Result (2026-10-31, 500 replications):** the statistics agree in all 2,500 fits (largest relative difference $4.3 \times 10^{-12}$), with no failed or rejected fit. The 5% rejection rates (reported only), identical for both implementations, next to x3's:

  | Fit | x3 (cluster component) | x4 (row-level) |
  |---|---|---|
  | OIM (LR) | 0.506 | 0.048 |
  | Robust (Wald) | 0.506 | 0.050 |
  | Clustered (Wald) | 0.122; $W/3$ against $F(3, 39)$: 0.102 | 0.098; $F$: 0.072 |
  | Weighted robust (Wald) | 0.462 | 0.062 |
  | Weighted clustered (Wald) | 0.134; $F$: 0.110 | 0.108; $F$: 0.082 |

  So the over-rejection of the model-based and robust tests for x3 comes from x3's cluster component: for x4, which has none, those tests are near the nominal 5%, although the outcome is correlated within clusters. The clustered tests reject somewhat too often for both predictors: about 10% for x4 and 12% for x3 against $\chi^2$ with these 40 clusters of very unequal size, less against $F(3, G - 1)$. Output `34_coverage_mc_multinomial_size_x4.csv`.
- **Design B, the independent-errors probit** (seeds 34261027 + r): the outcome drawn as $\arg\max_j(\eta_{ij} + \varepsilon_{ij})$ with $\varepsilon_{ij} = \Phi^{-1}(U_{ij})$ and the cluster copula applied to each $U_{ij}$ separately (each $\varepsilon_{ij}$ is then exactly standard normal and independent across $j$ within a row, so the marginal model is exactly the independent-errors probit). True values chosen so that both tests have a true null: x2's coefficients are zero in every equation (test 1 for x2), and Train's slopes equal Bus's (test 2 for Bus and Train); the other slopes as in design A, scaled by $\sqrt{6}/\pi$ to the probit's scale, the intercepts solved for the same shares. The probit's five fits and design A's 31 intervals: 77,500 indicators (the logit on these data is script 35b).
- **Design B's result (script 35, probit fits, 2026-10-31).** At M3p, on the owner's instruction, script 35 fits the probit only: five fits × 31 intervals × 500 replications = 77,500 indicators. The logit on the same data is script 35b (below).
  - The true values: x2's coefficients 0 in every equation; Bus and Train with the same slopes, $\sqrt6/\pi$ times design A's Bus slopes (x1 0.3898, Middle 0.2339, High 0.4678); Walk x1 0.6238, Middle $-0.2339$, High 0.3119. The intercepts, solved on `sim_ols_pw`'s covariates for the shares 0.40, 0.25, 0.20 and 0.15 by script 29's fixed point (41 iterations): Bus $-0.5085202511$, Train $-0.6687303727$, Walk $-0.7230423487$.
  - **The pass condition holds:** all 77,500 interval indicators agree (the largest difference between interval bounds is $7.0 \times 10^{-12}$), and all 22,500 test statistics (tests (a) and (b), nine per fit) agree under the decision rule (largest relative difference $3.5 \times 10^{-11}$). No fit failed or was rejected, by either implementation.
  - **The integrate() check of the Gauss–Legendre reference** (every 25th replication, 20 in all, reported only): log likelihood within $2.2 \times 10^{-16}$, information $3.1 \times 10^{-16}$, OIM SEs $7.8 \times 10^{-16}$, AMEs $3.5 \times 10^{-16}$ and their Jacobian $3.0 \times 10^{-15}$; the score under integrate() at the Gauss–Legendre estimate at most $1.3 \times 10^{-11}$.
  - **Nominal coverage** (reported only; package = reference), range across the 15 coefficients and 16 AMEs: OIM 0.556–0.968 (coefficients) and 0.552–0.962 (AMEs); robust 0.556–0.968 and 0.546–0.964; clustered 0.886–0.946 and 0.906–0.952; weighted robust 0.584–0.954 and 0.570–0.952; weighted clustered 0.890–0.940 and 0.900–0.948. As in design A, the unclustered SEs ignore the within-cluster correlation of the errors.
  - **The size of the two tests** at 5% (reported only; package = reference): test (a) on x2 (3 df) and test (b) on Bus and Train (4 df):

    | Fit | Test (a), x2 | Test (b), Bus and Train |
    |---|---|---|
    | OIM (LR) | 0.690 | 0.344 |
    | Robust (Wald) | 0.694 | 0.346 |
    | Clustered (Wald) | 0.200; $W/3$ against $F(3, 39)$: 0.166 | 0.134; $W/4$ against $F(4, 39)$: 0.104 |
    | Weighted robust (Wald) | 0.632 | 0.318 |
    | Weighted clustered (Wald) | 0.186; $F$: 0.148 | 0.144; $F$: 0.104 |

    The unclustered tests over-reject heavily, most for x2, whose cluster component is correlated within clusters like the errors. The clustered tests are closer to nominal but still above it, more so for x2 than for test (b), and the $F(q, G - 1)$ reference narrows the gap. The 40 clusters are of very unequal size (the design draws their sizes from exponential weights). These rates are reported for teaching, not judged.
  - **Run time:** 227 minutes in 16 worker processes (base R's `parallel`) on this machine. A replication's median time in a worker was 198 s for the reference and 213 s for the package's five fits with the targets' true AMEs, which the script recomputes for each fit (five times where two would do). Output files `35_mc_multinomial_probit_{indicators,summary,fits,tests,int_check}.csv`.
- **The logit under design B (script 35b, added after M3p, 2026-10-31).** The logit fitted to design B's probit data by both implementations (script 34's reference method), all five SE types, on design B's 500 replications exactly as script 35 draws them (the script checks that its true coefficients are identical to those script 35 wrote). No coverage: under a probit data-generating process the logit's pseudo-true coefficients and AMEs are unknown. The two nulls hold for the logit too: x2 affects no outcome, so its pseudo-true logit coefficients are zero; Bus and Train have the same slopes, so their pseudo-true logit slopes are equal.
  - **Agreement:** all 22,500 test statistics (tests (a) and (b), nine per fit) agree under the decision rule (largest relative difference $1.5 \times 10^{-11}$). No fit failed or was rejected, by either implementation.
  - **Sizes at 5%** (reported only; package = reference), with the probit's from script 35 for comparison:

    | Fit | Test (a), x2: logit | probit | Test (b), Bus and Train: logit | probit |
    |---|---|---|---|---|
    | OIM (LR) | 0.682 | 0.690 | 0.348 | 0.344 |
    | Robust (Wald) | 0.696 | 0.694 | 0.344 | 0.346 |
    | Clustered (Wald) | 0.198; $F(3, 39)$: 0.156 | 0.200; 0.166 | 0.146; $F(4, 39)$: 0.110 | 0.134; 0.104 |
    | Weighted robust (Wald) | 0.632 | 0.632 | 0.316 | 0.318 |
    | Weighted clustered (Wald) | 0.188; $F$: 0.144 | 0.186; 0.148 | 0.140; $F$: 0.108 | 0.144; 0.104 |

    The misspecified link changes the sizes little; the grouping of the data, not the link, drives them. Run time 11 minutes (one process). Output `35b_mc_multinomial_logit_b_tests.csv`.
- **Targets:** the true coefficients (for the probit link under design A and the logit link under design B, the pseudo-true values are unknown, so only the package–reference agreement is judged there), and the sample AMEs at the true parameters for the true link.
- **Pass condition:** the package and the R reference agree on every interval indicator, on the same seeds (CONVENTIONS 7), and on every test statistic under the decision rule. Every fit that fails or is rejected is counted by implementation; a package failure where the reference succeeds is a fail.
- **Reported only:** nominal coverage; in design B the size of the two tests (LR, robust and clustered Wald; with $\chi^2$ and as $W/q$ against $F(q, G - 1)$, as script 26); in design A their power. *Design A's power was not reported. That is recorded, not redone (RELEASE_1_0_PLAN.md, R0-D15, 2026-11-12).*
- **The R reference:** the logit as in script 32, without `marginaleffects` (analytic AMEs; `marginaleffects` checked on every 25th replication, as script 25); the probit by MD4's composite Gauss–Legendre reference, checked against the integrate() reference on every 25th replication.

### Rerunning the pipeline (M6)

The fresh-clone verification (M6, run 2026-10-31 to 2026-11-01) reran scripts 28 to 35b from a clone and reproduced every output. What it established for the next rerun:

- **Where the outputs went** (until 2026-11-02; since then every output follows the variable, as the next subsection records). Only the reference files followed `RAIDERMETRICS_REF_DIR`: do-files 30 and 31 and scripts 30b and 32 write them there, and script 33 reads them from there. Every other output goes to `validation/output/`, `validation/data/` or `data/` whatever the setting: the do-files' logs and data files, script 29's data, the CSVs of scripts 30b, 32 and 33, and the Monte Carlo outputs of scripts 34, 35 and 35b at 500 replications (with fewer, set by `RAIDERMETRICS_MC_REPS`, they go to a temporary folder). A rerun that must leave the committed files untouched therefore runs in a fresh clone: copy the committed outputs aside, run, and compare.
- **The Stata add-ons.** Of these do-files only 28 reads the tools folder (`local adodir`, for SPost13's `mlogtest`); 30 and 31 use Stata's own commands only.
- **Expected differences.** Everything else is identical by MD5, and Stata's files equal value for value:
  - Stata's timing rows, the quantities beginning `seconds`: 21 rows of script 28's results (`a_many_*` `seconds`; `k_p*` `seconds_default` and `seconds_tight`) and 66 of script 30's edge file;
  - script 29: the `<timestamp>` field of `validation/data/sim_multinomial.dta` (haven writes the time of writing) and the zip entry dates of `data/sim_multinomial.omv` (its five entries are identical);
  - none from scripts 32 and 33 since 2026-11-01. They wrote their CSVs with `write.csv`, which gives CRLF endings on Windows, until they were switched to `write_csv_lf` on that date; a rerun since is byte-identical to the committed files.
- **Run times on this machine.** M6's were measured with other jobs running: script 35's 16 workers ran throughout, and the other scripts, the test suite and both UI suites ran alongside them. Only script 29 ran alone. The third column gives the other runs' times as recorded; whether other jobs ran alongside them was not recorded, except for script 30b's run, which ran alone.

  | Script | M6 (with other jobs running) | Other runs |
  |---|---|---|
  | 28 | 19.8 min | |
  | 29 | 47 s (alone) | |
  | 30 | 99.0 min | 93 min (the committed run) |
  | 30b | (written after M6) | 5.2 min (2026-11-01, alone) |
  | 31 | 11.6 min | |
  | 32 | 29.2 min | |
  | 33 | 10 s | |
  | 34 | 67.5 min | |
  | 35 | 280.8 min, 16 workers | 227 min (M3p) |
  | 35b | 26.7 min | 11 min (its first run) |
  | `test_local()` | 38.1 min | 13.2 min (2026-11-01, alone, 451 tests) |
  | UI suite, all four item files | 62.0 min (2.7.41), 59.6 min (28.14) | |

- **The test suite:** at M5, 448 tests and 20,856 expectations, 8 skipped (the weighted fits' Stata AIC and BIC); with script 30b's comparisons (2026-11-01), 451 tests and 21,280 expectations, 8 skipped.
- **The warnings of scripts 34 and 35b** ("There were 50 or more warnings"). Ten replications of each, rerun on 2026-11-01 with every warning captured with the call that raised it, show that all of them come from `VGAM::vglm` at `epsilon = 1e-14`, in pairs: "iterations terminated because half-step sizes are very small" and "some quantities such as z, residuals, SEs may be inaccurate due to convergence at a half-step". At so tight a tolerance the change in the deviance between iterations falls to its rounding error, so VGAM's step-halving ends the iterations at the optimum and warns. They are harmless:
  - every full-model fit is then polished by Newton steps with the analytic information to $g'H^{-1}g < 10^{-24}$, with its gradient asserted below $10^{-9}$, and the reference's SEs come from the analytic information, never from VGAM;
  - the restricted fits of the LR tests use `vglm`'s log likelihood directly, and the package's statistics, computed independently, agree with them in every replication (largest relative differences $1.4 \times 10^{-11}$ and $4.3 \times 10^{-12}$ for x3 and x4 in script 34, $1.5 \times 10^{-11}$ in script 35b).

  In the ten replications, script 34 raised 18 pairs (3 in the design A fits, 7 in the fits with x3 or x4, 8 in the restricted fits) and script 35b 6 (3 and 3); at 500 replications that is roughly 900 and 300 warnings, which R summarizes as "50 or more". Script 30b's `vglm` fits warn too, before the same polish: the half-step pair in five cases (x_pb, f_rare, f_one_drop and both no_pred fits), and in nc1 and nc2 "fitted probabilities numerically 0 or 1" with VGAM's working-weight floor, for the row at x1 = 200, whose fitted probability is numerically 1 by design (Stata notes "1 observation completely determined").

  **They reach R's summary line too** (the R7 gate of 1.0.0, 2026-11-14, judgment J1). Script 30b's stderr holds "There were 50 or more warnings (use warnings() to see the first 50)" and nothing else, as 34's and 35b's do. A rerun with every warning captured found 536, all raised inside VGAM:
  - "fitted probabilities numerically 0 or 1" (`slot`), 248;
  - "fitted values close to 0 or 1" (`tfun`), 248;
  - the working-weight floor (`checkwz`), 26 (24 on 3 elements, 2 on 1);
  - the half-step pair (`vglm.fitter`), 7 pairs (14 warnings).

  Its three outputs were byte-identical to the committed ones. CLAUDE.md ("Common commands") counts that summary line, alone on stderr, as an empty stderr for these three scripts.

### Rerunning the pipeline (2026-11-02)

Scripts 28 to 35b were rerun in the working repository on 2026-11-02, one at a time in pipeline order, with `RAIDERMETRICS_REF_DIR` set to a scratch folder outside it, and reproduced every output. A fresh clone is no longer needed. What the rerun established for the next one:

- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` unset, every script writes where the table above says. With it set (since 2026-11-02), every output goes to that folder instead: the log and three data files of do-file 28, script 29's `sim_multinomial.{csv,dta}` and `sim_multinomial.omv`, the log, data file and edge references of do-file 30, script 30b's references and CSV, the log and references of do-file 31, script 32's references and CSV, script 33's CSV, and the Monte Carlo CSVs of scripts 34, 35 and 35b (at 500 replications; with fewer, set by `RAIDERMETRICS_MC_REPS`, they still go to a temporary folder). Nothing then reads `validation/reference/`: script 30b reads do-file 30's data file and edge references, script 33 the references, and script 35b script 35's indicators, all from the same folder. The other inputs are the committed data: `validation/data/sim_ols_pw.{csv,dta}` (28, 29, 35, 35b), `sim_multinomial.dta` (30, 31) and `sim_multinomial.csv` (32), not script 29's rerun copies, which equal them byte for byte (the CSV) or value for value (the `.dta`), and `sim_ols.csv` (34, 35, 35b). Do-files 30 and 31 still stop while their output exists. A rerun with the variable set leaves every tracked file untouched: afterwards `git status` listed no output, data or reference file.
- **Script 33 and script 30b's edge references.** The first rerun stopped at script 33 ("argument is of length zero"). Script 33 listed every `r_mnreg_*.rds` file in the reference folder and compared each with Stata's grid, so it also read script 30b's `r_mnreg_edge_{logit,probit}.rds`, which have no base. Commit `12e4e23` (2026-11-01) added those files, and nothing caught the break because the pipeline was not rerun past script 30b; the committed version of script 33 fails the same way on the committed references. Script 33 now names the 13 grid files of script 32 (both links × the five SE types at base Car, and base Train for the logit's OIM and clustered fits and the probit's OIM fit) and stops before comparing anything, naming the missing and the unexpected files, unless the grid files it finds are exactly those 13: a new file in the folder never enters the comparison unnoticed. Checked: its CSV is byte-identical to the committed one (whose run predates script 30b's files), on the rerun's references and on the committed ones; it stops with an extra grid-named file in the folder and with one of the 13 removed. The rule that follows is in CLAUDE.md (Conventions): when a script adds files to a shared folder, every later script of its pipeline that reads the folder is rerun before the change is committed.
- **The comparisons** (CONVENTIONS 7): byte identity by SHA-256 where the output is deterministic; every other value under the decision rule; the Monte Carlo interval indicators exactly.
- **Expected differences.** Byte-identical: `sim_multinomial.csv`, the 15 `r_mnreg_*.rds` references (which match `SHA256SUMS`), the CSVs of scripts 30b, 32 and 33, and every Monte Carlo CSV of scripts 34, 35 and 35b, so the 77,500 interval indicators of design A and the 77,500 of design B agree exactly. The differences, all expected:
  - **Stata's timing rows,** the quantities beginning `seconds`: 21 rows of `28_stata_multinomial_results.dta` and 66 of `stata_mnreg_edge_behavior.dta`, as at M6. Every other value of every `.dta` file, and every label, is exactly equal.
  - **The `.dta` header timestamps** (haven and Stata write the time of writing): `sim_multinomial.dta` (haven), do-file 28's three files, do-file 30's two and the ten Stata references of do-file 31.
  - **The padding of Stata's `.dta` files:** the bytes after the NUL terminator of the fixed-width variable-name, format, value-label-name and variable-label fields, in the value labels' and characteristics' name fields and after the sort list's terminator. Stata leaves them unset, so they hold whatever memory held; no reader uses them. The multinomial references carry no dated notes.
  - **The zip entry dates of `sim_multinomial.omv`;** its five entries are identical.
  - **Log lines of do-files 28, 30 and 31** (their `validation/output/` logs): the log's path; the opening, run and closing times; each `save` command echoed as written (with the folder's macro) and Stata's messages after it, with the new folder's path and, before a save into the new folder, the note "(file … not found)"; the reference folder that do-files 30 and 31 print; and the run times they print (do-file 28's fits by number of categories and by `intpoints()`, do-file 30's fit lines, do-file 31's fit and margins times), including the spaces that pad a time to its width. No other line differs.
- **The Stata batch logs** were scanned for the license's serial number and licensee as CONVENTIONS 7 describes ("The serial-number scan") and deleted. The scan of 2026-11-02 read the 16 batch logs of the four pipelines' do-files (01 to 31) before any was deleted. It found neither the serial number nor either banner line in any kept file, in any of the repository's 150 revisions, or in any commit message or identity. The licensee's name and organization appear only where the owner is named as the author, as CONVENTIONS 7 expects. Scripts 32 to 35b write no batch log, and the scan after them found none.
- **Run times on this machine,** one at a time (the build of a fresh clone, about a minute, overlapped do-file 28): 28 19.0 min, 29 1.4 min, 30 93.2 min, 30b 5.2 min, 31 10.4 min, 32 9.8 min, 33 3.2 s, 34 26.1 min, 35 259.4 min in 16 worker processes (the default of `RAIDERMETRICS_MC_WORKERS`, as at M6), 35b 34.4 min: about 7.6 h in all. Script 34 took 67.5 min at M6, when other jobs ran alongside it.
  - **In the R7 gate of 1.0.0** (2026-11-14, a fresh clone, every R script pinned to the performance cores at High priority, one at a time): 28 10.0 min, 29 23.7 s, 30 51.1 min, 30b 5.7 min, 31 6.2 min, 32 10.5 min, 33 3.7 s, 34 28.1 min, 35 198.0 min in 16 workers, 35b 11.8 min. About 5.4 h in all (RELEASE_1_0_PLAN.md Section 6, "R7 result").

**The rerun of do-file 28 (2026-11-03).** After its SPost13 install was replaced by a stop (`r(601)`, the opening of this spec), do-file 28 was rerun with `RAIDERMETRICS_REF_DIR` set to a scratch folder, after ORDINAL_SPEC's do-files 19 to 22 (its Section 4, "The rerun of 2026-11-03"). Its three data files are exactly equal to the committed ones in every value and label (96,000, 53,370 and 19,985 values) except the 21 timing rows; the bytes differ only in the classes above. Its log differs only in the lines listed above and in the block that ran when `mlogtest` was missing, whose echoed install commands are now the stop's three lines (the block is skipped either way, as SPost13 is in the tools folder); it took 17.6 min. Its batch log was scanned with the ordinal ones and deleted.

---

## 5. Tests (`tests/testthat/`)

1. **Parity with the Stata references,** both links × five SE cases, default and non-default base: coefficients, SEs, $z$, $p$, CIs, $\ell$, $\ell_0$, the model test, pseudo $R^2$, AIC and BIC (unweighted), relative risk ratios, AMEs, MEMs and predictive margins with their SEs, both tests.
2. **Parity with the R references.**
3. **Headless `mnreg()` calls:** every table and its visibility, the Outcome columns, the LR and Wald titles, the hidden weighted items with their footnotes, the base-outcome footnote and its stale and absent fallbacks, and the syntax-mode round trip with spaced names and a chosen base.
4. **Edge cases** (script 30's file and the M0 cases), each against Stata's fit and, for the 19 fits per link that script 30b covers, against its R reference too; and script 30b's references against Stata's fits under the decision rule:
   - two categories (`dep_two_categories`), one category, an empty category (dropped, with the INFO Notice);
   - a numeric outcome with non-integer, negative and non-consecutive codes, giving results identical to the codes 1 to $J$ (Stata: mreldif 0, M0 a);
   - more than 10 and more than 30 categories;
   - **separation that must be rejected:** a covariate splitting one outcome from the rest (complete and quasi-complete), a covariate splitting two groups of outcomes, a factor level all in one outcome (omitted with its rows, including the reference level), a factor level with an empty outcome cell, the reference level with an empty cell, a combination of covariates splitting one outcome from the rest (`separation_combination`);
   - **the negative controls,** none of which may be rejected: a covariate separating one outcome from the base only (x_pb), a covariate separating two non-base outcomes only (x_pn), a combination separating one outcome from the base only (cpair), a level with an outcome seen once (f_rare), one row at a fitted probability of numerically 1 (nc1), and nc1 with x1 multiplied by $10^5$ (nc2);
   - each for both links;
   - missing values, an empty dataset, names with spaces and accents, ordered factors (converted), one cluster, weights under OIM, weights multiplied by 10, all weights 1.
5. **`.init()` on a zero-row data frame,** both links, a coded and a labeled outcome.
6. **Convergence:** a refit at stricter thresholds agrees within $10^{-12}$; a low iteration limit triggers `not_converged`.
7. **The quadrature:** the package's rule against `integrate()` at `rel.tol = 1e-12` on the bundled data, every row and outcome: $\ln P$ within the MD3 budget; probabilities summing to 1 within $10^{-14}$; the derivative integrals against central differences.
8. **The data-level-weights Notice.**
9. **Every existing test still passes,** including the ASCII guard and `test-messages.R`, extended to `R/mnreg.b.R`, and the `identical()` guard on the shared code (Section 3; *not needed, since no shared code changed: Section 3, "M3 design decisions"*).

All tests run against jmvcore 2.7.35.

---

## 6. Phases

| Phase | Work | Done when |
|---|---|---|
| M0 | Gap check, `28_stata_multinomial_behavior.do`, the R comparison, the separation theory | Done 2026-10-30 (this draft) |
| M1 | This specification | Approved 2026-10-30, with MD1 to MD7 settled |
| M2 | Stage A: the data script (run) and drafts of scripts 30 to 33 (not run). Stage B, after owner review: the references and the comparison | Stata and R agree under the decision rule for every link, SE case and base. The reference files are read-only |
| M3 | `mnreg_fit()` for the **logit**: the shared-code change under its guard, estimation, SEs, relative risk ratios, margins, both tests, the outcome rules and the separation rule; tests 1, 2, 4 and 6 for the logit; script 34, design A, logit fits | Those tests pass, and design A's logit indicators agree on every interval |
| M3p | The **probit**, built only after M3 passes (decision 5): the quadrature, its derivatives, margins and tests; test 7; the probit rows of tests 1, 2, 4 and 6; script 34's probit fits and script 35, design B | All tests pass, every design A and B indicator agrees, and the probit fit time on the bundled data ($n = 2{,}000$, $J = 4$) is measured and reported (MD3) |
| M4 | The jamovi layer (`mnreg.*.yaml`, `R/mnreg.b.R`), headless tests 3, 5 and 8, the Data Library entry for `sim_multinomial.omv` | Tests pass; the module builds and installs into 2.7.41 (hard rules 2 and 7) |
| M5 | The UI suite: `uitest/clickthrough_mnreg.yaml` (Section 7), in 2.7.41 and 28.14 | Every check passes in both series, with the same displayed text |
| M6 | Fresh-clone verification by a new subagent | The independent run agrees |
| M7 | Release 0.5.0: versions, README, NEWS, the library submission update. **Not released on its own:** its README sections and NEWS entry were written with 0.6.0 at F7 (2026-11-03; FRACTIONAL_SPEC Section 6), as 0.3.0's were with 0.4.0 | The owner approves the release. **Released with 0.6.0** (`release-0.6.0`). The library submission moved to RELEASE_1_0_PLAN.md, R9 (2026-11-12) |

At every phase, Claude Code commits only when the owner asks, and pushes only when the owner explicitly says to push.

---

## 7. Click-through items (`uitest/clickthrough_mnreg.yaml`)

The UI suite runs these in both series at M5 (CONVENTIONS 7). The data are "Simulated multinomial data" (`sim_multinomial.omv`) from the Data Library. Unless an item says otherwise, the model is mode on x1 and x2, with f1 in Factors, logit, model-based, the Base outcome box at None. Every number names its source (`mnreg_fit()` or a reference file); every text is the headless tests' (`test-mnreg-headless.R`), word for word.

**M5 result (2026-10-31):** the 25 items are `uitest/clickthrough_mnreg.yaml` (416 checks). The full suite (ols, binreg, ordreg and mnreg) passed in both series with the dev-0.5 build of each installed: 2.7.41, 1,196 of 1,196 checks (88 items); 28.14, 1,196 of 1,196. Every check displayed the same text in both series except the timing. The probit with every table on (item 24) took 9.8 s from the click to the results settled and the status bar at Ready in each series (9,776 ms and 9,773 ms; 250 ms polling). `%APPDATA%\jamovi` was restored byte for byte after each run, and to its state before the first manual launch at the end.

1. **Defaults:** Model Fit (N 2,000, $\ell$, "LR χ²" on 12 df, pseudo $R^2$, AIC, BIC) with its two footnotes; Coefficients with an Outcome column (Bus, Train, Walk; 15 rows) and the footnote "Base outcome: Car (the default; choose another in Base outcome). Each coefficient compares an outcome with Car: …"; Average Marginal Effects with an Outcome column, 16 rows; Tests of Each Predictor Across Outcomes, on by default (MD6): LR, x1 and x2 on 3 df, f1 on 6 df, with the base and independence footnotes. The Marginal Effects and Tests boxes start collapsed.
2. **The Base outcome box:** it lists "- None -" first, then Car, Bus, Train, Walk, in both series; it starts at None when mode is assigned; a chosen level sticks across reruns and after other options change.
3. **Probit:** every table with `mnreg_fit(link = "probit")`'s numbers; the Relative risk ratios checkbox disabled (`link:logit`) and the table hidden; the footnote "Probit: the outcomes' errors are independent standard normal variables, each with variance 1." and the probit form of the base footnote.
4. **Robust, then Clustered on cluster_id:** estimates unchanged; "Wald χ²" in Model Fit and both test tables; under Robust the independence footnote's Robust form ("Robust standard errors allow for unequal variances but not for grouped observations. …"); under Clustered, Clusters 40 and the cluster footnote on Model Fit ("… the clustered test can reject too often …") and on both test tables ("… the clustered tests can reject too often …").
5. **Relative risk ratios** (logit): the table, with the footnotes "Relative risk ratios, exp(coefficient): the factor by which a one-unit increase multiplies the ratio of the outcome's probability to Car's." and the intercept row's.
6. **Base outcome Train:** the Outcome column lists Car, Bus and Walk; the coefficients equal `r_mnreg_logit_oim_b3.rds`; the log likelihood, every AME and both test tables are unchanged and are not blanked while the analysis reruns (their `clearWith` omits `baseLevel`), while Coefficients is; the footnote reads "Base outcome: Train." without "(the default …)".
7. **A stale base:** with Train chosen, the outcome changed to a computed three-category variable without Train: the INFO Notice "'Train' is not a level of '…', so the default base outcome, …, is used." (the outcome quoted, as in every Notice that names it) and the default base.
8. **mode_code set to Continuous, then back to Nominal** (it is bundled as Integer, Nominal): with Train chosen for mode, mode_code set to Continuous and made the outcome: the Base outcome box disabled; the base chosen earlier ignored without a Notice (decision 8); the footnote "Base outcome: 1 (the default; to choose another, set mode_code to Nominal and choose it in Base outcome)."; the same estimates as mode with outcomes labeled 1 to 4. Set back to Nominal, the box is enabled with 1, 2, 3, 4, and the stale Train gives the INFO Notice.
9. **Marginal effects at the means:** the evaluation-point footnote.
10. **Predictive margins by factor level:** 12 rows (3 levels × 4 outcomes), with no $z$ or $p$.
11. **Tests of each predictor:** under Robust, "Wald χ²" with the Wald footnote; with Base outcome Train, the same statistics as with Car.
12. **Tests for combining outcomes:** six rows in one Outcomes column ("Car and Bus" … "Train and Walk"), each on 4 df; LR under OIM, Wald under Clustered; the same statistics with base Train, whose footnote names Train.
13. **Probability weights w under model-based:** the rejection "Probability weights require Robust or Clustered standard errors."
14. **Clustered with w:** "Log pseudolikelihood"; AIC and BIC hidden with their footnote; the sum of weights; both test tables Wald.
15. **The outcome rules:** a computed two-category variable rejected with the message pointing to Binary Regression; a computed outcome with 11 categories gives the `dep_many_categories` WARNING and is fitted; one with 31 categories is rejected; **a computed outcome with 10 categories** gives 45 coefficient rows (9 outcome groups), 40 rows in each effects table and 45 rows in Tests for Combining Outcomes, readable in the results panel (screenshot).
16. **Separation:** a computed factor whose level never has Walk is rejected, naming the factor, the level and Walk and advising a merge (MD2); a computed covariate that splits Walk from the other outcomes is rejected with `separation_split`; a quasi-complete split, with no Factors hint (decision 6); a computed covariate that separates Bus from Car only (as x_pb) is fitted with no Notice.
17. **An Integer outcome stored out of code order** (a copy of mode_code, Nominal, its levels reordered in Setup to 3, 1, 4, 2). The levels are reordered in Setup, which creates the same condition as typed values (stored order different from code order) and tests the same code path. The Base outcome box lists the stored order; the analysis uses code order, with the `categories_by_code` Notice naming base 1; the estimates equal mode_code's; reordering the levels again changes nothing.
18. **A text outcome imported in alphabetical order** (mode's values from a CSV: Bus, Car, Train, Walk): no Notice (decision 5); the default base is Bus, the first listed; after the levels are reordered in Setup to Car, Bus, Train, Walk, the results equal mode's.
19. **Missing values in x1:** N drops, with the Notice. An empty dataset: no crash.
20. **Data-level weights:** jamovi's warning, then the module's INFO Notice, with unweighted numbers.
21. **Syntax mode:** the copied call names `baseLevel` (`NULL`, or the chosen level) and, run in R with `pkgload::load_all()`, reproduces item 14's numbers, with base Train as well.
22. **Save and reopen:** an `mnreg` analysis with a chosen base and every table on restores; so do the `ols`, `binreg` and `ordreg` analyses in the same file.
23. **The Data Library:** "Simulated multinomial data" has seven columns, with mode Nominal in the order Car, Bus, Train, Walk, mode_code Integer, and its description. The other three datasets are unchanged.
24. **The probit with everything on** (every table and test (b)): completes, and its elapsed time is recorded (reported, not judged; Section 3, "M4 design decisions").
25. **Every visibility rule,** in both series:
    - panel: Confidence level enabled only with Confidence interval (`ci`); Relative risk ratios only with Logit (`link:logit`); the Base outcome box disabled for a Continuous outcome;
    - results: Lower and Upper columns (`ci`) in Coefficients, Relative Risk Ratios, both effects tables and Predictive Margins; Clusters (`seType:cluster`); AIC and BIC hidden with weights; Relative Risk Ratios (`rrr && link:logit`); each effects table, Predictive Margins and each test table by its checkbox;
    - toggling a visibility-only option (Confidence interval) does not blank the tables; changing the base outcome blanks only Coefficients and Relative Risk Ratios while the analysis reruns.

---

## 8. Acceptance

Version 0.5 is complete when:
- every test and decision rule in Sections 4 and 5 passes, for both links;
- both Monte Carlo designs agree with the R reference on every interval indicator and every test statistic;
- the package's probit fit time on the bundled data ($n = 2{,}000$, $J = 4$) has been measured at M3p and reported (MD3);
- every UI-suite item passes in both jamovi series;
- the independent verification in Phase M6 agrees;
- the owner approves the release.
