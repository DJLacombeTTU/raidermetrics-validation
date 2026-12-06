* 38a_stata_fractional_ml.do
*
* The Stata ml evaluator for the fractional logit and probit (FRACTIONAL_SPEC.md,
* Section 0, FD3): the judged Stata reference wherever fracreg fails to reach
* the maximum. It defines programs only and writes nothing; scripts 38 and 39
* run it with
*   do validation/38a_stata_fractional_ml.do
* Validation-only; nothing here ships.
*
* The objective (FRACTIONAL_SPEC.md, Section 1): q_i = y ln G(eta) +
* (1 - y) ln(1 - G(eta)), G the logistic or standard normal cdf, each term
* on the log scale and dropped when its weight y or 1 - y is 0, so a row at
* 0 or 1 whose fitted value rounds to its own boundary contributes 0, not a
* missing value:
*   logit:  ln G(eta) = -ln(1 + exp(-eta)) for eta >= 0, eta - ln(1 + exp(eta))
*           for eta < 0 (ln1p), and ln(1 - G(eta)) = ln G(-eta);
*   probit: lnnormal(eta) and lnnormal(-eta).
* The score in eta and minus its second derivative (the observed information):
*   logit:  y - G, and G (1 - G) = exp(ln G + ln(1 - G));
*   probit: y r1 - (1 - y) r0 and y r1 (r1 + eta) + (1 - y) r0 (r0 - eta),
*           r1 = exp(lnnormalden(eta) - lnnormal(eta)),
*           r0 = exp(lnnormalden(eta) - lnnormal(-eta)), the weight clamped to
*           [0, 1], its true range.
*
* fracml y xvars [pweight] [if] [in], link(logit|probit) [vce(...) tolopts(...)]
*   fits by ml model lf2 at the tolerances in tolopts(), starting from the
*   intercept-only maximizer G^-1(ybar_w); then, as script 22 does for its
*   gologit2 reference, takes up to five plain Newton steps b + g V (g and
*   V = (-H)^-1 the analytic gradient and inverse Hessian at b, from an OIM
*   evaluation with the weights as iweights) while the standardized
*   gradient max_k |g_k| sqrt(V_kk) is at least 1e-10 (scale-free, unlike
*   script 22's test on the gradient itself), and evaluates the requested fit
*   at the final b with iterate(0). It posts e(cmd) "fracml", e(ll_0) (the
*   closed form), e(max_gradient), e(std_gradient), e(polish_steps), and
*   e(converged) = 1 only when ml converged and the standardized gradient is
*   below 1e-10.

capture program drop fracml_lf2
program define fracml_lf2
    version 19
    args todo b lnfj g1 H
    tempvar xb lG lGc lam h r1 r0
    mleval `xb' = `b', eq(1)
    quietly {
        if "$FRML_LINK" == "logit" {
            generate double `lG' = cond(`xb' >= 0, -ln1p(exp(-`xb')), `xb' - ln1p(exp(`xb')))
            generate double `lGc' = cond(`xb' <= 0, -ln1p(exp(`xb')), -`xb' - ln1p(exp(-`xb')))
        }
        else {
            generate double `lG' = lnnormal(`xb')
            generate double `lGc' = lnnormal(-`xb')
        }
        replace `lnfj' = cond($ML_y1 > 0, $ML_y1 * `lG', 0) + cond($ML_y1 < 1, (1 - $ML_y1) * `lGc', 0)
        if (`todo' == 0) exit
        if "$FRML_LINK" == "logit" {
            generate double `lam' = $ML_y1 - exp(`lG')
            generate double `h' = exp(`lG' + `lGc')
        }
        else {
            generate double `r1' = exp(lnnormalden(`xb') - `lG')
            generate double `r0' = exp(lnnormalden(`xb') - `lGc')
            generate double `lam' = cond($ML_y1 > 0, $ML_y1 * `r1', 0) - cond($ML_y1 < 1, (1 - $ML_y1) * `r0', 0)
            generate double `h' = cond($ML_y1 > 0, $ML_y1 * `r1' * (`r1' + `xb'), 0) + ///
                cond($ML_y1 < 1, (1 - $ML_y1) * `r0' * (`r0' - `xb'), 0)
            replace `h' = min(max(`h', 0), 1)
        }
        replace `g1' = `lam'
        if (`todo' == 1) exit
        mlmatsum `lnfj' `H' = -`h', eq(1, 1)
    }
end

capture program drop fracml
program define fracml, eclass
    version 19
    syntax varlist(fv min=1) [pweight] [if] [in], Link(string) [VCE(passthru) TOLopts(string)]
    gettoken y xs : varlist
    assert inlist("`link'", "logit", "probit")
    global FRML_LINK `link'
    marksample touse
    local wexp ""
    if "`weight'" != "" local wexp "[`weight'`exp']"
    * the intercept-only maximizer and its log pseudolikelihood (closed form)
    tempvar wv
    if "`weight'" != "" quietly generate double `wv' `exp' if `touse'
    else quietly generate double `wv' = 1 if `touse'
    quietly summarize `wv' if `touse', meanonly
    local W = r(sum)
    tempvar wy
    quietly generate double `wy' = `wv' * `y' if `touse'
    quietly summarize `wy' if `touse', meanonly
    local ybar = r(sum) / `W'
    local ll0 = `W' * (`ybar' * ln(`ybar') + (1 - `ybar') * ln(1 - `ybar'))
    local c0 = cond("`link'" == "logit", logit(`ybar'), invnormal(`ybar'))
    local mlspec "lf2 fracml_lf2 (`y': `y' = `xs') `wexp' if `touse', `vce'"
    ml model `mlspec'
    ml init `y':_cons=`c0'
    ml maximize, `tolopts'
    local conv0 = e(converged)
    local ic0 = e(ic)
    * Polish (script 22): plain Newton steps from an OIM evaluation (the
    * weights as iweights, so its V is the inverse weighted Hessian), while
    * the standardized gradient max_k |g_k| sqrt(V_kk) is at least 1e-10. The
    * standardized gradient is unchanged when a covariate is rescaled; the
    * gradient itself is not (nc2 multiplies x1 by 1e5).
    local polish_steps = 0
    tempname b1 g1 V1
    local hspec "lf2 fracml_lf2 (`y': `y' = `xs') if `touse'"
    if "`weight'" != "" local hspec "lf2 fracml_lf2 (`y': `y' = `xs') [iweight`exp'] if `touse'"
    forvalues r = 0/5 {
        matrix `b1' = e(b)
        quietly ml model `hspec'
        quietly ml init `b1', copy
        quietly ml maximize, iterate(0)
        matrix `g1' = e(gradient)
        matrix `V1' = e(V)
        mata: st_numscalar("FRML_SG", max(abs(st_matrix("`g1'")) :* sqrt(diagonal(st_matrix("`V1'"))')))
        mata: st_numscalar("FRML_GMAX", max(abs(st_matrix("`g1'"))))
        local sg = scalar(FRML_SG)
        local gmax = scalar(FRML_GMAX)
        if `sg' < 1e-10 | `r' == 5 {
            * the requested fit at b
            quietly ml model `mlspec'
            quietly ml init `b1', copy
            quietly ml maximize, iterate(0)
            continue, break
        }
        matrix `b1' = `b1' + `g1' * `V1'
        quietly ml model `mlspec'
        quietly ml init `b1', copy
        quietly ml maximize, iterate(0)
        local polish_steps = `r' + 1
    }
    ereturn scalar ll_0 = `ll0'
    ereturn scalar max_gradient = `gmax'
    ereturn scalar std_gradient = `sg'
    ereturn scalar converged = (`conv0' == 1 & `sg' < 1e-10)
    ereturn scalar ic = `ic0'
    ereturn scalar polish_steps = `polish_steps'
    ereturn local frml_link "`link'"
    ereturn local cmd "fracml"
end
