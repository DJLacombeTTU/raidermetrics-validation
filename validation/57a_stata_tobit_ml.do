* 57a_stata_tobit_ml.do
*
* The Stata ml evaluator for censored and truncated normal regression
* (TOBIT_SPEC.md, Section 4, "The evaluator limml"): it polishes every Stata
* reference of script 58, and is the judged Stata reference of script 57
* (COUNT_SPEC's cntml approach). It defines programs only and writes nothing;
* scripts 57 and 58 run it with
*   do validation/57a_stata_tobit_ml.do
* Validation-only; nothing here ships.
*
* The model (TOBIT_SPEC.md, Section 1, "The general form"): y* = xb + e,
* e ~ N(0, sigma^2), s = ln sigma (equation 2, a constant). Row i has an
* observation interval [lo, hi] (lo = hi: a point; lo missing: -infinity;
* hi missing: +infinity) and a truncation interval (ta, tb) (missing:
* infinite). Its log likelihood:
*   point     lnnormalden(z) - s, z = (y - mu)/sigma
*   interval  ln{Phi(zh) - Phi(zl)}, [lo, hi] intersected with (ta, tb)
*   minus     ln{Phi(ztb) - Phi(zta)} (0 without truncation)
* ln{Phi(zh) - Phi(zl)} is computed as a difference of upper-tail
* probabilities when zl > 0 and of lower-tail ones otherwise. Derivatives in
* (mu, s), with r = phi(z)/P and the z-terms 0 at an infinite bound:
*   interval  g_mu = -(r_h - r_l)/sigma, g_s = -(z_h r_h - z_l r_l),
*             h_mumu = -(z_h r_h - z_l r_l)/sigma^2 - g_mu^2,
*             h_mus = (r_h - r_l)/sigma - (z_h^2 r_h - z_l^2 r_l)/sigma - g_mu g_s,
*             h_ss = (1 - z_h^2) z_h r_h - (1 - z_l^2) z_l r_l - g_s^2
*   point     g_mu = z/sigma, g_s = z^2 - 1, h_mumu = -1/sigma^2,
*             h_mus = -2z/sigma, h_ss = -2z^2
*
* limml y [xvars] [pweight] [if] [in], lo(varname) hi(varname) ta(varname)
*       tb(varname) [vce(...) tolopts(...) from(matrix)]
*   fits by ml model lf2 at the tolerances in tolopts(), from the matrix in
*   from() (in limml's parameterization, ln sigma last) when given, otherwise
*   from OLS on the rows seen as points, ln sigma the log root mean square
*   residual; then, as cntml, up to five plain Newton steps b + g V from an
*   OIM evaluation (weights as iweights) while the standardized gradient
*   max_k |g_k| sqrt(V_kk) is at least 1e-10, and the requested fit at the
*   final b with iterate(0). Equations: the outcome's (named after it) and
*   lnsigma. It posts e(cmd) "limml", e(max_gradient), e(std_gradient),
*   e(polish_steps), e(ml_rc) and e(ml_converged) (ml's own; r(430) is
*   accepted), and e(converged) = 1 only when the standardized gradient is
*   below 1e-10.

* log P(lo < y* < hi) and its derivatives, for variables lo and hi (missing:
* infinite), into the variables lp gm gs hmm hms hss
capture program drop limml_iv
program define limml_iv
    version 19
    args lo hi mu sig lp gm gs hmm hms hss
    tempvar zl zu rl ru zl0 zu0
    quietly {
        generate double `zl' = (`lo' - `mu') / `sig' if $ML_samp
        generate double `zu' = (`hi' - `mu') / `sig' if $ML_samp
        replace `lp' = cond(missing(`zl') & missing(`zu'), 0, ///
            cond(missing(`zl'), lnnormal(`zu'), ///
            cond(missing(`zu'), lnnormal(-`zl'), ///
            cond(`zl' > 0, lnnormal(-`zl') + ln1m(exp(lnnormal(-`zu') - lnnormal(-`zl'))), ///
                lnnormal(`zu') + ln1m(exp(lnnormal(`zl') - lnnormal(`zu'))))))) if $ML_samp
        generate double `rl' = cond(missing(`zl'), 0, exp(lnnormalden(`zl') - `lp')) if $ML_samp
        generate double `ru' = cond(missing(`zu'), 0, exp(lnnormalden(`zu') - `lp')) if $ML_samp
        generate double `zl0' = cond(missing(`zl'), 0, `zl') if $ML_samp
        generate double `zu0' = cond(missing(`zu'), 0, `zu') if $ML_samp
        replace `gm' = -(`ru' - `rl') / `sig' if $ML_samp
        replace `gs' = -(`zu0' * `ru' - `zl0' * `rl') if $ML_samp
        replace `hmm' = -(`zu0' * `ru' - `zl0' * `rl') / `sig'^2 - `gm'^2 if $ML_samp
        replace `hms' = (`ru' - `rl') / `sig' - (`zu0'^2 * `ru' - `zl0'^2 * `rl') / `sig' - `gm' * `gs' if $ML_samp
        replace `hss' = (1 - `zu0'^2) * `zu0' * `ru' - (1 - `zl0'^2) * `zl0' * `rl' - `gs'^2 if $ML_samp
    }
end

capture program drop limml_lf2
program define limml_lf2
    version 19
    args todo b lnfj g1 g2 H
    tempvar mu pt lo hi z lp gm gs hmm hms hss tlp tgm tgs thmm thms thss h11 h12 h22
    tempname s
    mleval `mu' = `b', eq(1)
    mleval `s' = `b', eq(2) scalar
    local sig = exp(scalar(`s'))
    quietly {
        generate byte `pt' = ($LIM_LO == $LIM_HI) & !missing($LIM_LO) if $ML_samp
        * an interval row's bounds, intersected with the truncation interval;
        * max() and min() ignore a missing argument
        generate double `lo' = cond(`pt', ., max($LIM_LO, $LIM_TA)) if $ML_samp
        generate double `hi' = cond(`pt', ., min($LIM_HI, $LIM_TB)) if $ML_samp
        replace `lo' = . if `pt' == 0 & missing($LIM_LO) & missing($LIM_TA)
        replace `hi' = . if `pt' == 0 & missing($LIM_HI) & missing($LIM_TB)
        foreach v in lp gm gs hmm hms hss tlp tgm tgs thmm thms thss {
            generate double ``v'' = 0 if $ML_samp
        }
        limml_iv `lo' `hi' `mu' `sig' `lp' `gm' `gs' `hmm' `hms' `hss'
        limml_iv $LIM_TA $LIM_TB `mu' `sig' `tlp' `tgm' `tgs' `thmm' `thms' `thss'
        generate double `z' = ($ML_y1 - `mu') / `sig' if $ML_samp
        replace `lnfj' = cond(`pt', lnnormalden(`z') - scalar(`s'), `lp') - `tlp'
        if (`todo' == 0) exit
        replace `g1' = cond(`pt', `z' / `sig', `gm') - `tgm'
        replace `g2' = cond(`pt', `z'^2 - 1, `gs') - `tgs'
        if (`todo' == 1) exit
        generate double `h11' = cond(`pt', -1 / `sig'^2, `hmm') - `thmm' if $ML_samp
        generate double `h12' = cond(`pt', -2 * `z' / `sig', `hms') - `thms' if $ML_samp
        generate double `h22' = cond(`pt', -2 * `z'^2, `hss') - `thss' if $ML_samp
        tempname d11 d12 d22
        mlmatsum `lnfj' `d11' = `h11', eq(1, 1)
        mlmatsum `lnfj' `d12' = `h12', eq(1, 2)
        mlmatsum `lnfj' `d22' = `h22', eq(2, 2)
        matrix `H' = (`d11', `d12' \ `d12'', `d22')
    }
end

capture program drop limml
program define limml, eclass
    version 19
    syntax varlist(fv min=1) [pweight] [if] [in], LO(varname) HI(varname) TA(varname) TB(varname) [VCE(passthru) TOLopts(string) FROM(string)]
    gettoken y xs : varlist
    global LIM_LO `lo'
    global LIM_HI `hi'
    global LIM_TA `ta'
    global LIM_TB `tb'
    marksample touse
    local wexp ""
    if "`weight'" != "" local wexp "[`weight'`exp']"
    local eqs "(`y': `y' = `xs') /lnsigma"
    local mlspec "lf2 limml_lf2 `eqs' `wexp' if `touse', `vce'"
    ml model `mlspec'
    if "`from'" != "" {
        ml init `from', copy
    }
    else {
        tempvar pt
        quietly generate byte `pt' = (`lo' == `hi') & !missing(`lo') if `touse'
        quietly regress `y' `xs' if `touse' & `pt'
        tempname b0
        matrix `b0' = (e(b), ln(sqrt(e(rss) / e(N))))
        ml model `mlspec'
        ml init `b0', copy
    }
    capture noisily ml maximize, `tolopts'
    local mlrc = _rc
    if !inlist(`mlrc', 0, 430) exit `mlrc'
    local conv0 = e(converged)
    local ic0 = e(ic)
    local polish_steps = 0
    tempname b1 g1 V1
    local hw ""
    if "`weight'" != "" local hw "[iweight`exp']"
    local hspec "lf2 limml_lf2 `eqs' `hw' if `touse'"
    forvalues r = 0/5 {
        matrix `b1' = e(b)
        quietly ml model `hspec'
        quietly ml init `b1', copy
        quietly ml maximize, iterate(0)
        matrix `g1' = e(gradient)
        matrix `V1' = e(V)
        mata: st_numscalar("LIM_SG", max(abs(st_matrix("`g1'")) :* sqrt(diagonal(st_matrix("`V1'"))')))
        mata: st_numscalar("LIM_GMAX", max(abs(st_matrix("`g1'"))))
        local sg = scalar(LIM_SG)
        local gmax = scalar(LIM_GMAX)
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
    ereturn local cmd "limml"
end
