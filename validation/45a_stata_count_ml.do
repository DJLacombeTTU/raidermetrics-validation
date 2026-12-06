* 45a_stata_count_ml.do
*
* The Stata ml evaluator for Poisson and NB2 regression (COUNT_SPEC.md,
* Section 4, "The evaluator cntml"): it polishes every Stata reference of
* script 46, and is the judged Stata reference of script 45 wherever poisson
* or nbreg fails to reach the maximum (FD3's approach for fractional
* regression). It defines programs only and writes nothing; scripts 45 and 46
* run it with
*   do validation/45a_stata_count_ml.do
* Validation-only; nothing here ships.
*
* Two evaluators: cntml_lf2p (Poisson, one equation) and cntml_lf2 (NB2).
* The log likelihoods, scores and observed information (COUNT_SPEC.md,
* Section 1), per row, eta = xb + offset, mu = exp(eta):
*   Poisson  y eta - mu - lngamma(y + 1); score y - mu; information mu.
*   NB2      a = ln alpha (equation 2, a constant), m = 1/alpha:
*            L1 + y ln mu - lngamma(y + 1) - (m + y) ln1p(alpha mu), where
*            L1 = lngamma(y + m) - lngamma(m) + y ln alpha = sum_{j<y}
*            ln1p(j alpha) (the stable form), used when alpha < 1e-4, the
*            largest y is between 1 and 1e5 and every y is a whole number;
*            otherwise the large-count form C - lngamma(m)
*            - y ln1p(1/(alpha mu)) - m ln1p(alpha mu), with C =
*            lngamma(y + m) - lngamma(y + 1), by Stirling's series without
*            cancelling terms for y >= 1e5 (validation/count_r_lib.R);
*            dpsi = psi(y + m) - psi(m) and dtri = psi'(y + m) - psi'(m) by
*            the same switch, as sum_{j<y} 1/(m + j) and -sum_{j<y} 1/(m + j)^2;
*            score in eta: (y - mu)/(1 + alpha mu);
*            score in a:   {ln1p(alpha mu) - dpsi}/alpha + (y - mu)/(1 + alpha mu);
*            d2/deta2:     -mu (1 + alpha y)/(1 + alpha mu)^2;
*            d2/deta da:   -(y - mu) alpha mu/(1 + alpha mu)^2;
*            d2/da2:       mu/(1 + alpha mu) + m^2 dtri - L/alpha
*                          - (y - mu) alpha mu/(1 + alpha mu)^2,
*                          L = ln1p(alpha mu) - dpsi.
*
* cntml y [xvars] [pweight] [if] [in], model(poisson|nb2)
*       [exposure(varname) offset(varname) vce(...) tolopts(...) from(matrix)]
*   fits by ml model lf2 at the tolerances in tolopts(), from the matrix in
*   from() when given (e.g. the command's e(b)), otherwise from the
*   intercept-only Poisson maximizer ln(sum w y / sum w e) and ln alpha = 0;
*   then, as script 22 does for its gologit2 reference and script 38a for
*   fracml, takes up to five plain Newton steps b + g V (g and V = (-H)^-1
*   the analytic gradient and inverse Hessian at b, from an OIM evaluation
*   with the weights as iweights) while the standardized gradient
*   max_k |g_k| sqrt(V_kk) is at least 1e-10, and evaluates the requested
*   fit at the final b with iterate(0). Equations: the outcome's (named after
*   it) and, for NB2, lnalpha. It posts e(cmd) "cntml", e(max_gradient),
*   e(std_gradient), e(polish_steps), e(cnt_model), e(cnt_stable) (1 if the
*   last evaluation used the stable sums), e(ml_rc) and e(ml_converged) (ml's
*   own return code and flag; r(430) is accepted, since ml started at the
*   maximum cannot meet its 1e-14 tests), and e(converged) = 1 only when the
*   standardized gradient is below 1e-10.

* Poisson: one equation, so ml passes todo b lnfj g1 H
capture program drop cntml_lf2p
program define cntml_lf2p
    version 19
    args todo b lnfj g1 H
    tempvar xb mu
    mleval `xb' = `b', eq(1)
    quietly {
        generate double `mu' = exp(`xb')
        replace `lnfj' = $ML_y1 * `xb' - `mu' - lngamma($ML_y1 + 1)
        if (`todo' == 0) exit
        replace `g1' = $ML_y1 - `mu'
        if (`todo' == 1) exit
        mlmatsum `lnfj' `H' = -`mu', eq(1, 1)
    }
end

* NB2: two equations (the outcome's and lnalpha), so todo b lnfj g1 g2 H
capture program drop cntml_lf2
program define cntml_lf2
    version 19
    args todo b lnfj g1 g2 H
    tempvar xb mu
    mleval `xb' = `b', eq(1)
    quietly {
        generate double `mu' = exp(`xb')
        tempname la
        mleval `la' = `b', eq(2) scalar
        local al = exp(scalar(`la'))
        local m = 1 / `al'
        tempvar L1 dpsi dtri L h11 h12 h22
        summarize $ML_y1 if $ML_samp, meanonly
        local ymax = r(max)
        count if $ML_samp & $ML_y1 != floor($ML_y1)
        if `al' < 1e-4 & `ymax' >= 1 & `ymax' <= 1e5 & r(N) == 0 {
            global CNT_STABLE 1
            generate double `L1' = 0
            generate double `dpsi' = 0
            generate double `dtri' = 0
            forvalues j = 0/`=`ymax' - 1' {
                replace `L1' = `L1' + ln1p(`j' * `al') if $ML_y1 > `j'
                replace `dpsi' = `dpsi' + 1 / (`m' + `j') if $ML_y1 > `j'
                replace `dtri' = `dtri' - 1 / (`m' + `j')^2 if $ML_y1 > `j'
            }
        }
        else {
            global CNT_STABLE 0
            generate double `dpsi' = digamma($ML_y1 + `m') - digamma(`m')
            generate double `dtri' = trigamma($ML_y1 + `m') - trigamma(`m')
        }
        if $CNT_STABLE {
            replace `lnfj' = `L1' + $ML_y1 * `xb' - lngamma($ML_y1 + 1) - (`m' + $ML_y1) * ln1p(`al' * `mu')
        }
        else {
            * the large-count form: ln G(y + m) - ln G(y + 1) by Stirling's
            * series for y >= 1e5 (a = y + m, b = y + 1), and
            * y ln alpha + y eta - y ln(1 + alpha mu) = -y ln1p(1/(alpha mu))
            tempvar C
            generate double `C' = cond($ML_y1 >= 1e5, ///
                (`m' - 1) * ln($ML_y1 + 1) + ($ML_y1 + `m' - 0.5) * ln1p((`m' - 1) / ($ML_y1 + 1)) - (`m' - 1) ///
                + 1 / (12 * ($ML_y1 + `m')) - 1 / (12 * ($ML_y1 + 1)) - 1 / (360 * ($ML_y1 + `m')^3) + 1 / (360 * ($ML_y1 + 1)^3), ///
                lngamma($ML_y1 + `m') - lngamma($ML_y1 + 1))
            replace `lnfj' = `C' - lngamma(`m') - cond($ML_y1 > 0, $ML_y1 * ln1p(1 / (`al' * `mu')), 0) - `m' * ln1p(`al' * `mu')
        }
        if (`todo' == 0) exit
        generate double `L' = ln1p(`al' * `mu') - `dpsi'
        replace `g1' = ($ML_y1 - `mu') / (1 + `al' * `mu')
        replace `g2' = `L' / `al' + ($ML_y1 - `mu') / (1 + `al' * `mu')
        if (`todo' == 1) exit
        generate double `h11' = -`mu' * (1 + `al' * $ML_y1) / (1 + `al' * `mu')^2
        generate double `h12' = -($ML_y1 - `mu') * `al' * `mu' / (1 + `al' * `mu')^2
        generate double `h22' = `mu' / (1 + `al' * `mu') + `m'^2 * `dtri' - `L' / `al' - ($ML_y1 - `mu') * `al' * `mu' / (1 + `al' * `mu')^2
        tempname d11 d12 d22
        mlmatsum `lnfj' `d11' = `h11', eq(1, 1)
        mlmatsum `lnfj' `d12' = `h12', eq(1, 2)
        mlmatsum `lnfj' `d22' = `h22', eq(2, 2)
        matrix `H' = (`d11', `d12' \ `d12'', `d22')
    }
end

capture program drop cntml
program define cntml, eclass
    version 19
    syntax varlist(fv min=1) [pweight] [if] [in], Model(string) [EXPosure(varname) OFFset(varname) VCE(passthru) TOLopts(string) FROM(string)]
    gettoken y xs : varlist
    assert inlist("`model'", "poisson", "nb2")
    assert "`exposure'" == "" | "`offset'" == ""
    global CNT_MODEL `model'
    global CNT_STABLE 0
    marksample touse
    if "`exposure'" != "" markout `touse' `exposure'
    if "`offset'" != "" markout `touse' `offset'
    local wexp ""
    if "`weight'" != "" local wexp "[`weight'`exp']"
    local eqopt ""
    if "`exposure'" != "" local eqopt ", exposure(`exposure')"
    if "`offset'" != "" local eqopt ", offset(`offset')"
    local eq1 "(`y': `y' = `xs'`eqopt')"
    local eqs "`eq1'"
    if "`model'" == "nb2" local eqs "`eq1' /lnalpha"
    local ev = cond("`model'" == "poisson", "cntml_lf2p", "cntml_lf2")
    local mlspec "lf2 `ev' `eqs' `wexp' if `touse', `vce'"
    ml model `mlspec'
    if "`from'" != "" {
        ml init `from', copy
    }
    else {
        tempvar wv e wy
        if "`weight'" != "" quietly generate double `wv' `exp' if `touse'
        else quietly generate double `wv' = 1 if `touse'
        if "`exposure'" != "" quietly generate double `e' = `exposure' if `touse'
        else if "`offset'" != "" quietly generate double `e' = exp(`offset') if `touse'
        else quietly generate double `e' = 1 if `touse'
        quietly generate double `wy' = `wv' * `y' if `touse'
        quietly replace `e' = `wv' * `e' if `touse'
        quietly summarize `wy' if `touse', meanonly
        local sy = r(sum)
        quietly summarize `e' if `touse', meanonly
        ml init `y':_cons = `=ln(`sy' / r(sum))'
    }
    * ml can stop with r(430) when it starts at the maximum (the command's
    * e(b)) and its 1e-14 tests cannot be met; the polish below is the
    * criterion, so r(430) is accepted and recorded (e(ml_rc))
    capture noisily ml maximize, `tolopts'
    local mlrc = _rc
    if !inlist(`mlrc', 0, 430) exit `mlrc'
    local conv0 = e(converged)
    local ic0 = e(ic)
    * Polish (script 22, script 38a): plain Newton steps from an OIM evaluation
    local polish_steps = 0
    tempname b1 g1 V1
    local hw ""
    if "`weight'" != "" local hw "[iweight`exp']"
    local hspec "lf2 `ev' `eqs' `hw' if `touse'"
    forvalues r = 0/5 {
        matrix `b1' = e(b)
        quietly ml model `hspec'
        quietly ml init `b1', copy
        quietly ml maximize, iterate(0)
        matrix `g1' = e(gradient)
        matrix `V1' = e(V)
        mata: st_numscalar("CNT_SG", max(abs(st_matrix("`g1'")) :* sqrt(diagonal(st_matrix("`V1'"))')))
        mata: st_numscalar("CNT_GMAX", max(abs(st_matrix("`g1'"))))
        local sg = scalar(CNT_SG)
        local gmax = scalar(CNT_GMAX)
        if `sg' < 1e-10 | `r' == 5 {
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
    ereturn scalar max_gradient = `gmax'
    ereturn scalar std_gradient = `sg'
    ereturn scalar converged = (`sg' < 1e-10)
    ereturn scalar ml_rc = `mlrc'
    ereturn scalar ml_converged = `conv0'
    ereturn scalar ic = `ic0'
    ereturn scalar polish_steps = `polish_steps'
    ereturn scalar cnt_stable = $CNT_STABLE
    ereturn local cnt_model "`model'"
    ereturn local cmd "cntml"
end
