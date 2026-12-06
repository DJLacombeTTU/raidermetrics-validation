* 50a_stata_zi_ml.do
*
* The Stata ml evaluator for the zero-inflated Poisson (ZIP) and NB2 (ZINB)
* models with a logit or probit inflation equation (COUNT_SPEC.md, Section 9,
* Z1, "The validation pipeline", the evaluator ziml): it polishes every Stata
* reference of script 51, and is the judged Stata reference of script 50
* wherever zip or zinb fails to reach the maximum. It defines programs only
* and writes nothing; scripts 50 and 51 run it with
*   do validation/50a_stata_zi_ml.do
* It also runs validation/45a_stata_count_ml.do, whose cntml polishes the fits
* without inflation. Validation-only; nothing here ships.
*
* The model, per row: eta = xb + offset (equation 1, the outcome's), zeta =
* zg (equation 2, inflate), a = ln alpha (equation 3, /lnalpha, ZINB);
* mu = exp(eta), pi = F(zeta), F invlogit() or normal(); p0 = exp(-mu) (ZIP)
* or (1 + alpha mu)^(-m), m = 1/alpha (ZINB). With lF = ln F, l1F = ln(1 - F),
* lf = ln f (f = F'), r = f'/f (logit 1 - 2F, probit -zeta):
*   y = 0:  ln L, L = F + (1 - F) p0, as a log-sum-exp; with
*           A = f/L, B = (1 - F) p0 / L and lp = ln p0's derivatives
*           lp_e, lp_ee, lp_a, lp_aa, lp_ea:
*           d/deta = B lp_e;  d/dzeta = A (1 - p0);  d/da = B lp_a;
*           d2/deta2 = B (lp_ee + lp_e^2) - (d/deta)^2, and the same pattern
*           in a and in (eta, a); d2/dzeta2 = A r (1 - p0) - (d/dzeta)^2;
*           d2/deta dzeta = -A p0 lp_e - (d/deta)(d/dzeta);
*           d2/dzeta da = -A p0 lp_a - (d/da)(d/dzeta);
*           ZIP: lp = -mu, lp_e = lp_ee = -mu. ZINB: lp = -m ln1p(alpha mu),
*           lp_e = -mu/(1 + alpha mu), lp_ee = -mu/(1 + alpha mu)^2,
*           lp_a = m {ln1p(alpha mu) - alpha mu/(1 + alpha mu)},
*           lp_ea = alpha mu^2/(1 + alpha mu)^2, lp_aa = -lp_a + lp_ea;
*   y > 0:  ln(1 - F) + the count model's ln P(y), whose derivatives are
*           cntml's (45a; NB2's dpsi and dtri by cntml's switch between the
*           stable sums and digamma/trigamma); in zeta, ln(1 - F) has the
*           derivatives -F and -F(1 - F) (logit) or -h and -h(h - zeta),
*           h = f/(1 - F) (probit); no cross terms with zeta.
*
* ziml y [xvars] [pweight] [if] [in], model(zip|zinb) link(logit|probit)
*      inflate(varlist | _cons) [exposure(varname) offset(varname) vce(...)
*      tolopts(...) from(matrix)]
*   fits by ml model lf2 from the matrix in from() (copied by position: the
*   command's e(b), whose order is ziml's), otherwise from 0 with the count
*   constant at the intercept-only Poisson maximizer and ln alpha 0; then up
*   to five plain Newton steps b + g V from an OIM evaluation (weights as
*   iweights) while the standardized gradient max_k |g_k| sqrt(V_kk) is at
*   least 1e-10, and evaluates the requested vce at the final b with
*   iterate(0), as cntml does. It posts e(cmd) "ziml", e(max_gradient),
*   e(std_gradient), e(polish_steps), e(zi_model), e(zi_link), e(ml_rc),
*   e(ml_converged), and e(converged) = 1 only when the standardized gradient
*   is below 1e-10.

do validation/45a_stata_count_ml.do

* The per-row derivatives in (eta, zeta, a) into the variables named
capture program drop ziml_rows
program define ziml_rows
    args y xb zb la todo lnfj de dz da dee dzz daa dez dea dza
    tempvar mu lF l1F lf r p0 lp lpe lpee lpa lpaa lpea lc ce cee ca caa cea mx logL A B q1 d1 d2 h
    quietly {
        generate double `mu' = exp(`xb')
        if "$ZI_LINK" == "logit" {
            generate double `lF' = cond(`zb' > 0, -ln1p(exp(-`zb')), `zb' - ln1p(exp(`zb')))
            generate double `l1F' = cond(`zb' > 0, -`zb' - ln1p(exp(-`zb')), -ln1p(exp(`zb')))
            generate double `lf' = `lF' + `l1F'
            generate double `r' = 1 - 2 * exp(`lF')
            generate double `d1' = -exp(`lF')
            generate double `d2' = -exp(`lf')
        }
        else {
            generate double `lF' = lnnormal(`zb')
            generate double `l1F' = lnnormal(-`zb')
            generate double `lf' = lnnormalden(`zb')
            generate double `r' = -`zb'
            generate double `h' = exp(`lf' - `l1F')
            generate double `d1' = -`h'
            generate double `d2' = -`h' * (`h' - `zb')
        }
        if "$ZI_MODEL" == "zip" {
            generate double `lp' = -`mu'
            generate double `lpe' = -`mu'
            generate double `lpee' = -`mu'
            generate double `lpa' = 0
            generate double `lpaa' = 0
            generate double `lpea' = 0
            generate double `lc' = `y' * `xb' - `mu' - lngamma(`y' + 1)
            generate double `ce' = `y' - `mu'
            generate double `cee' = -`mu'
            generate double `ca' = 0
            generate double `caa' = 0
            generate double `cea' = 0
        }
        else {
            local al = exp(`la')
            local m = 1 / `al'
            tempvar q dpsi dtri L1 Lr
            generate double `q' = `al' * `mu'
            generate double `lp' = -`m' * ln1p(`q')
            generate double `lpe' = -`mu' / (1 + `q')
            generate double `lpee' = -`mu' / (1 + `q')^2
            generate double `lpa' = `m' * (ln1p(`q') - `q' / (1 + `q'))
            generate double `lpea' = `al' * `mu'^2 / (1 + `q')^2
            generate double `lpaa' = -`lpa' + `lpea'
            * the count part of the positive rows, as cntml (45a)
            summarize `y' if $ML_samp, meanonly
            local ymax = r(max)
            if `al' < 1e-4 & `ymax' >= 1 & `ymax' <= 1e5 {
                generate double `L1' = 0
                generate double `dpsi' = 0
                generate double `dtri' = 0
                forvalues j = 0/`=`ymax' - 1' {
                    replace `L1' = `L1' + ln1p(`j' * `al') if `y' > `j'
                    replace `dpsi' = `dpsi' + 1 / (`m' + `j') if `y' > `j'
                    replace `dtri' = `dtri' - 1 / (`m' + `j')^2 if `y' > `j'
                }
                generate double `lc' = `L1' + `y' * `xb' - lngamma(`y' + 1) - (`m' + `y') * ln1p(`q')
            }
            else {
                generate double `dpsi' = digamma(`y' + `m') - digamma(`m')
                generate double `dtri' = trigamma(`y' + `m') - trigamma(`m')
                generate double `lc' = lngamma(`y' + `m') - lngamma(`y' + 1) - lngamma(`m') ///
                    - cond(`y' > 0, `y' * ln1p(1 / `q'), 0) - `m' * ln1p(`q')
            }
            generate double `Lr' = ln1p(`q') - `dpsi'
            generate double `ce' = (`y' - `mu') / (1 + `q')
            generate double `ca' = `Lr' / `al' + `ce'
            generate double `cee' = -`mu' * (1 + `al' * `y') / (1 + `q')^2
            generate double `cea' = -(`y' - `mu') * `q' / (1 + `q')^2
            generate double `caa' = `mu' / (1 + `q') + `m'^2 * `dtri' - `Lr' / `al' - (`y' - `mu') * `q' / (1 + `q')^2
        }
        * the zeros
        generate double `mx' = max(`lF', `l1F' + `lp')
        generate double `logL' = `mx' + ln(exp(`lF' - `mx') + exp(`l1F' + `lp' - `mx'))
        replace `lnfj' = cond(`y' == 0, `logL', `l1F' + `lc')
        if (`todo' == 0) exit
        generate double `A' = exp(`lf' - `logL')
        generate double `B' = exp(`l1F' + `lp' - `logL')
        generate double `p0' = exp(`lp')
        generate double `q1' = -expm1(`lp')
        replace `de' = cond(`y' == 0, `B' * `lpe', `ce')
        replace `dz' = cond(`y' == 0, `A' * `q1', `d1')
        replace `da' = cond(`y' == 0, `B' * `lpa', `ca')
        replace `dee' = cond(`y' == 0, `B' * (`lpee' + `lpe'^2) - (`B' * `lpe')^2, `cee')
        replace `daa' = cond(`y' == 0, `B' * (`lpaa' + `lpa'^2) - (`B' * `lpa')^2, `caa')
        replace `dea' = cond(`y' == 0, `B' * (`lpea' + `lpe' * `lpa') - `B' * `lpe' * `B' * `lpa', `cea')
        replace `dzz' = cond(`y' == 0, `A' * `r' * `q1' - (`A' * `q1')^2, `d2')
        replace `dez' = cond(`y' == 0, -`A' * `p0' * `lpe' - `B' * `lpe' * `A' * `q1', 0)
        replace `dza' = cond(`y' == 0, -`A' * `p0' * `lpa' - `B' * `lpa' * `A' * `q1', 0)
    }
end

* ZIP: two equations, so ml passes todo b lnfj g1 g2 H
capture program drop ziml_lf2p
program define ziml_lf2p
    version 19
    args todo b lnfj g1 g2 H
    tempvar xb zb de dz da dee dzz daa dez dea dza
    mleval `xb' = `b', eq(1)
    mleval `zb' = `b', eq(2)
    quietly foreach v in de dz da dee dzz daa dez dea dza {
        generate double ``v'' = .
    }
    ziml_rows $ML_y1 `xb' `zb' 0 `todo' `lnfj' `de' `dz' `da' `dee' `dzz' `daa' `dez' `dea' `dza'
    if (`todo' == 0) exit
    quietly {
        replace `g1' = `de'
        replace `g2' = `dz'
    }
    if (`todo' == 1) exit
    tempname h11 h12 h22
    mlmatsum `lnfj' `h11' = `dee', eq(1, 1)
    mlmatsum `lnfj' `h12' = `dez', eq(1, 2)
    mlmatsum `lnfj' `h22' = `dzz', eq(2, 2)
    matrix `H' = (`h11', `h12' \ `h12'', `h22')
end

* ZINB: three equations, so todo b lnfj g1 g2 g3 H
capture program drop ziml_lf2
program define ziml_lf2
    version 19
    args todo b lnfj g1 g2 g3 H
    tempvar xb zb de dz da dee dzz daa dez dea dza
    tempname la
    mleval `xb' = `b', eq(1)
    mleval `zb' = `b', eq(2)
    mleval `la' = `b', eq(3) scalar
    quietly foreach v in de dz da dee dzz daa dez dea dza {
        generate double ``v'' = .
    }
    ziml_rows $ML_y1 `xb' `zb' `=scalar(`la')' `todo' `lnfj' `de' `dz' `da' `dee' `dzz' `daa' `dez' `dea' `dza'
    if (`todo' == 0) exit
    quietly {
        replace `g1' = `de'
        replace `g2' = `dz'
        replace `g3' = `da'
    }
    if (`todo' == 1) exit
    tempname h11 h12 h13 h22 h23 h33
    mlmatsum `lnfj' `h11' = `dee', eq(1, 1)
    mlmatsum `lnfj' `h12' = `dez', eq(1, 2)
    mlmatsum `lnfj' `h13' = `dea', eq(1, 3)
    mlmatsum `lnfj' `h22' = `dzz', eq(2, 2)
    mlmatsum `lnfj' `h23' = `dza', eq(2, 3)
    mlmatsum `lnfj' `h33' = `daa', eq(3, 3)
    matrix `H' = (`h11', `h12', `h13' \ `h12'', `h22', `h23' \ `h13'', `h23'', `h33')
end

capture program drop ziml
program define ziml, eclass
    version 19
    syntax varlist(fv min=1) [pweight] [if] [in], Model(string) Link(string) INFlate(string) ///
        [EXPosure(varname) OFFset(varname) VCE(passthru) TOLopts(string) FROM(string)]
    gettoken y xs : varlist
    assert inlist("`model'", "zip", "zinb")
    assert inlist("`link'", "logit", "probit")
    assert "`exposure'" == "" | "`offset'" == ""
    global ZI_MODEL `model'
    global ZI_LINK `link'
    marksample touse
    if "`exposure'" != "" markout `touse' `exposure'
    if "`offset'" != "" markout `touse' `offset'
    local zvars = cond(strtrim("`inflate'") == "_cons", "", "`inflate'")
    if "`zvars'" != "" markout `touse' `zvars'
    local wexp ""
    if "`weight'" != "" local wexp "[`weight'`exp']"
    local eqopt ""
    if "`exposure'" != "" local eqopt ", exposure(`exposure')"
    if "`offset'" != "" local eqopt ", offset(`offset')"
    local eqs "(`y': `y' = `xs'`eqopt') (inflate: `zvars')"
    if "`model'" == "zinb" local eqs "`eqs' /lnalpha"
    local ev = cond("`model'" == "zip", "ziml_lf2p", "ziml_lf2")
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
    capture noisily ml maximize, `tolopts'
    local mlrc = _rc
    if !inlist(`mlrc', 0, 430) exit `mlrc'
    local conv0 = e(converged)
    local ic0 = e(ic)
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
        mata: st_numscalar("ZI_SG", max(abs(st_matrix("`g1'")) :* sqrt(diagonal(st_matrix("`V1'"))')))
        mata: st_numscalar("ZI_GMAX", max(abs(st_matrix("`g1'"))))
        local sg = scalar(ZI_SG)
        local gmax = scalar(ZI_GMAX)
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
    ereturn local zi_model "`model'"
    ereturn local zi_link "`link'"
    ereturn local cmd "ziml"
end
