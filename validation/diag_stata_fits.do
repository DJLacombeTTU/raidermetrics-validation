* diag_stata_fits.do
*
* The fits of 1.2.0's plot-grid and elasticity references, for do-files 92
* and 93 (DIAGNOSTICS_SPEC.md, Sections 5, 6 and 11.2): every family, model
* and case of pipeline 85's Part A, on script 74a's terms data
* (validation/data/sim_terms_<family>.dta, committed), with a model of all of
* Section 11.1's term kinds,
*   x1 x2 i.f1 i.f2 lninc ihsw c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.lninc#c.x1
*   c.ihsw#c.ihsw
* (covariate x covariate, factor x covariate, factor x factor, a square, a
* log and an IHS covariate; lninc = ln(income) and ihsw = asinh(wealth)
* generated, the chain rule in the Mata engine, diag_stata_mata.do), at
* 85's tolerances and polishing (limml for the Tobit family), and two Tobit
* cases more: nzlow_oim, a nonzero lower limit with an upper one (the outcome
* max(ycens, 1) censored at 1 and 4), and nzlower_oim, a nonzero lower limit
* only (censored at 1). Each fit
* reloads its data (Section 11.2). After each fit dgfits sets up the engine
* and calls the do-file's callback. Each do-file reads it with -include-
* after 57a_stata_tobit_ml.do, terms_stata_lib.do, terms_stata_mata.do,
* terms_stata_mi.do and diag_stata_mata.do. Not a pipeline step, so not
* numbered.
*
* Copied unchanged from 85_stata_transform.do: the generalized ordered
* model's programs (ordgen_lf2, ordgen_p, ordgen_fit, ordgen; script 22's,
* through 77 and 85), casew, fr_repost_mb and fdfit.
*
* dgfits <callback>: for every fit, with the globals T_FAM, T_MODEL, T_CASE
* and T_SPEC (dg) for the rows, it calls <callback>, which reads
*   DG_EQS      the prediction scales (eq of each row), "-" for the one
*               scale of a single-prediction model (posted as "")
*   DG_STATS    the engine's statistic for each scale (dgm_block's stat)
*   DG_A, DG_B  the Tobit family's limits ("." when absent)
*   DG_WSUM     "[aweight = w]" with probability weights, else ""
*   DG_WVAR     "w" or ""
*   DG_NOLEV    1 under first differences (no predicted levels: no margins
*               plot, no eyex or eydx; V0-E), else ""
*   DG_CNT      the count models' command (poisson, nbreg, zip, zinb), else ""
*   DG_MARG     1 when margins can follow the fit (its x_ cross-checks):
*               not after limml (the Tobit family) nor the multinomial probit
*               (minutes per margins call), else ""
*   DG_PRED     margins' predict() option for each scale, "-" for its
*               default
* The data stay in memory for the callback, with e() the fit's.
* dgbundled <callback> (at the end of this file): the bundled-data cases. With the
* global DG_ONLY set to a model's name, only that model's first case runs
* (the do-files' timing runs; CLAUDE.md, rule 16 from 1.1.0).

* ------------------------------------------------- the ml reference programs
* The generalized ordered model in gologit2's form,
*   P(y > j) = F(theta_j),  theta_j = x'b_j + c_j,  j = 1 .. E = J - 1,
* so P(y <= j) = F(kappa_j - x'b_j) with kappa_j = -c_j. Equation j is named
* eq<j>. Parallel predictors share one b through constraints. F is the
* logistic or normal cdf, by $ORD_LINK. Validation-only; nothing here ships.

* lf2 evaluator: log likelihood, analytic scores and analytic Hessian.
* For an observation in category k, P = F(theta_{k-1}) - F(theta_k), with
* F(theta_0) = 1 and F(theta_J) = 0:
*   dlnP/dtheta_e         = {f(theta_e) 1(e = k-1) - f(theta_e) 1(e = k)} / P
*   d2lnP/dtheta_e^2      = {f'(theta_e) 1(e = k-1) - f'(theta_e) 1(e = k)} / P - g_e^2
*   d2lnP/dtheta_e dtheta_m = -g_e g_m  (e != m)
capture program drop ordgen_lf2
program define ordgen_lf2
    version 19
    args todo b lnfj
    local E = $ORD_NEQ
    forvalues e = 1/`E' {
        local g`e' : word `=3 + `e'' of `0'
    }
    local H : word `=4 + `E'' of `0'
    if "$ORD_LINK" == "logit" {
        local F  "invlogit(@)"
        local f  "(invlogit(@) * invlogit(-(@)))"
        local df "(invlogit(@) * invlogit(-(@)) * (1 - 2 * invlogit(@)))"
    }
    else {
        local F  "normal(@)"
        local f  "normalden(@)"
        local df "(-(@) * normalden(@))"
    }
    quietly {
        forvalues e = 1/`E' {
            tempvar t`e'
            mleval `t`e'' = `b', eq(`e')
        }
        * a: the bound F(theta_{k-1}); c: the bound F(theta_k)
        tempvar Fa fa da Fc fc dc P
        generate double `Fa' = 1 if $ML_y1 == 1
        generate double `fa' = 0 if $ML_y1 == 1
        generate double `da' = 0 if $ML_y1 == 1
        generate double `Fc' = 0 if $ML_y1 == `E' + 1
        generate double `fc' = 0 if $ML_y1 == `E' + 1
        generate double `dc' = 0 if $ML_y1 == `E' + 1
        forvalues e = 1/`E' {
            local Fe  = subinstr("`F'", "@", "`t`e''", .)
            local fe  = subinstr("`f'", "@", "`t`e''", .)
            local dfe = subinstr("`df'", "@", "`t`e''", .)
            replace `Fa' = `Fe' if $ML_y1 == `e' + 1
            replace `fa' = `fe' if $ML_y1 == `e' + 1
            replace `da' = `dfe' if $ML_y1 == `e' + 1
            replace `Fc' = `Fe' if $ML_y1 == `e'
            replace `fc' = `fe' if $ML_y1 == `e'
            replace `dc' = `dfe' if $ML_y1 == `e'
        }
        generate double `P' = `Fa' - `Fc'
        replace `lnfj' = ln(`P')
        if (`todo' == 0) exit
        forvalues e = 1/`E' {
            replace `g`e'' = (`fa' * ($ML_y1 == `e' + 1) - `fc' * ($ML_y1 == `e')) / `P'
        }
        if (`todo' == 1) exit
        forvalues e = 1/`E' {
            forvalues m = `e'/`E' {
                tempname d`e'_`m'
                if `m' == `e' {
                    mlmatsum `lnfj' `d`e'_`m'' = (`da' * ($ML_y1 == `e' + 1) - `dc' * ($ML_y1 == `e')) / `P' ///
                        - `g`e'' * `g`e'', eq(`e')
                }
                else mlmatsum `lnfj' `d`e'_`m'' = -`g`e'' * `g`m'', eq(`e', `m')
            }
        }
        capture matrix drop `H'
        forvalues e = 1/`E' {
            tempname R
            forvalues m = 1/`E' {
                if `m' >= `e' matrix `R' = nullmat(`R'), `d`e'_`m''
                else matrix `R' = nullmat(`R'), `d`m'_`e'''
            }
            matrix `H' = nullmat(`H') \ `R'
        }
    }
end

* predict after ordgen: pr (the default) for outcome(#), the category index
capture program drop ordgen_p
program define ordgen_p
    version 19
    syntax newvarname [if] [in] [, PR Outcome(integer 1)]
    marksample touse, novarlist
    local E = e(k_cat) - 1
    if `outcome' < 1 | `outcome' > `E' + 1 {
        display as error "outcome() must be 1 to `=`E' + 1'"
        exit 198
    }
    local F = cond("`e(ord_link)'" == "logit", "invlogit(@)", "normal(@)")
    tempvar ta tc
    quietly {
        if `outcome' > 1 {
            _predict double `ta' if `touse', xb equation(#`=`outcome' - 1')
            local Fa = subinstr("`F'", "@", "`ta'", .)
        }
        else local Fa "1"
        if `outcome' <= `E' {
            _predict double `tc' if `touse', xb equation(#`outcome')
            local Fc = subinstr("`F'", "@", "`tc'", .)
        }
        else local Fc "0"
        generate `typlist' `varlist' = (`Fa') - (`Fc') if `touse'
        label variable `varlist' "Pr(`e(depvar)' == `outcome')"
    }
end

* Fit: model npl (only `vary' varies) or full; the outcome must be coded
* 1 .. J. The thresholds-only log likelihood goes to ml through lf0(), so
* e(chi2) is the LR test under OIM and the Wald test otherwise, as for
* gologit2 and ologit.
capture program drop ordgen_fit
program define ordgen_fit, eclass
    version 19
    syntax varlist(fv min=2) [pweight] [, Model(string) Vary(string) Link(string) VCE(passthru) TOLopts(string) XCons(numlist)]
    gettoken y xs : varlist
    quietly levelsof `y' if !missing(`y'), local(cats)
    local J : word count `cats'
    forvalues j = 1/`J' {
        local cj : word `j' of `cats'
        assert `cj' == `j'
    }
    local E = `J' - 1
    global ORD_NEQ `E'
    global ORD_LINK `link'
    local wexp ""
    if "`weight'" != "" local wexp "[`weight'`exp']"
    * the thresholds-only fit: ll0 = sum_j W_j ln(W_j / W), and the start
    tempvar wv
    if "`weight'" != "" quietly generate double `wv' `exp'
    else quietly generate double `wv' = 1
    marksample touse
    quietly summarize `wv' if `touse', meanonly
    local W = r(sum)
    local ll0 = 0
    local init ""
    local above = `W'
    forvalues j = 1/`J' {
        quietly summarize `wv' if `touse' & `y' == `j', meanonly
        local ll0 = `ll0' + r(sum) * ln(r(sum) / `W')
        local above = `above' - r(sum)
        if `j' < `J' {
            local pj = `above' / `W'
            local cj = cond("`link'" == "logit", logit(`pj'), invnormal(`pj'))
            local init "`init' eq`j':_cons=`cj'"
        }
    }
    * equations and constraints
    local eqs "(eq1: `y' = `xs')"
    forvalues j = 2/`E' {
        local eqs "`eqs' (eq`j': `xs')"
    }
    local clist ""
    if "`model'" == "npl" {
        fvexpand `xs'
        local terms "`r(varlist)'"
        local c = 900
        foreach t of local terms {
            * a base or omitted column, on any component of a product
            * (2o.f1#1b.f2): no constraint (an addition to script 22's copy,
            * whose models had no products)
            if regexm("`t'", "(^|#)([0-9]+[bo]+|co|o)\.") continue
            local isvary : list t in vary
            if `isvary' continue
            forvalues j = 2/`E' {
                local ++c
                constraint define `c' [eq1]`t' = [eq`j']`t'
                local clist "`clist' `c'"
            }
        }
    }
    * xcons(): further constraints, already defined (77: the LR tests' zero
    * constraints, terms_stata_lib.do's tlr); an addition to script 22's copy
    local clist "`clist' `xcons'"
    local clist = trim("`clist'")
    local copt = cond("`clist'" != "", "constraints(`clist')", "")
    * waldtest(-E): the model test covers every coefficient but the constants
    * of the E equations, as in gologit2
    local mlspec "lf2 ordgen_lf2 `eqs' `wexp' if `touse', `vce' `copt' lf0(`E' `ll0') waldtest(-`E')"
    ml model `mlspec'
    ml init `init'
    ml maximize, `tolopts'
    local conv0 = e(converged)
    local ic0 = e(ic)
    * Polish: if the gradient is not yet below 1e-10 in every element, take
    * plain Newton steps b + g V, with g and V = (-H)^-1 the analytic gradient
    * and inverse Hessian of this evaluator at b (an OIM evaluation, with the
    * weights as iweights so that H is the weighted Hessian; V respects the
    * constraints). ml maximize does not take such a step itself once the
    * gain in the log likelihood, about g'Vg/2, is below the precision of the
    * log likelihood. Then the requested fit is evaluated at the new b with
    * iterate(0). At most five steps.
    local polish_steps = 0
    tempname b1 g1 V1
    local hspec "lf2 ordgen_lf2 `eqs' if `touse', `copt'"
    if "`weight'" != "" local hspec "lf2 ordgen_lf2 `eqs' [iweight`exp'] if `touse', `copt'"
    forvalues r = 1/5 {
        mata: st_numscalar("ORD_GMAX", max(abs(st_matrix("e(gradient)"))))
        if scalar(ORD_GMAX) < 1e-10 continue, break
        matrix `b1' = e(b)
        quietly ml model `hspec'
        quietly ml init `b1', copy
        quietly ml maximize, iterate(0)
        matrix `g1' = e(gradient)
        matrix `V1' = e(V)
        matrix `b1' = `b1' + `g1' * `V1'
        ml model `mlspec'
        ml init `b1', copy
        ml maximize, iterate(0)
        local polish_steps = `r'
    }
    mata: st_numscalar("ORD_GMAX", max(abs(st_matrix("e(gradient)"))))
    local gmax = scalar(ORD_GMAX)
    local cown : list clist - xcons
    if "`cown'" != "" constraint drop `cown'
    * Base and omitted levels exactly 0 in b and V (as gologit2's
    * basecategoryfix): ml leaves them at about 1e-17
    tempname bb vv om
    matrix `bb' = e(b)
    matrix `vv' = e(V)
    _ms_omit_info `vv'
    matrix `om' = r(omit)
    local k = colsof(`bb')
    forvalues c = 1/`k' {
        if `om'[1, `c'] == 1 {
            matrix `bb'[1, `c'] = 0
            forvalues r = 1/`k' {
                matrix `vv'[`c', `r'] = 0
                matrix `vv'[`r', `c'] = 0
            }
        }
    }
    ereturn repost b = `bb' V = `vv'
    * ml leaves e(ll_0) missing when there are constraints
    ereturn scalar ll_0 = `ll0'
    * Under OIM the model test is the LR test against the thresholds-only fit
    * (ml reports a Wald test when there are constraints); under robust and
    * clustered SEs it stays the Wald test
    if "`e(crittype)'" == "log likelihood" & "`e(chi2type)'" != "LR" {
        ereturn local chi2type "LR"
        ereturn scalar chi2 = 2 * (e(ll) - e(ll_0))
        ereturn scalar p = chi2tail(e(df_m), e(chi2))
    }
    local mdflt ""
    forvalues j = 1/`J' {
        local mdflt "`mdflt' predict(pr outcome(`j'))"
    }
    ereturn local cmd "ordgen"
    ereturn local predict "ordgen_p"
    ereturn local marginsok "default PR Outcome(passthru)"
    ereturn local marginsdefault "`mdflt'"
    ereturn local ord_link "`link'"
    ereturn local ord_model "`model'"
    ereturn scalar k_cat = `J'
    ereturn scalar k_eform = `E'
    ereturn scalar r2_p = 1 - e(ll) / e(ll_0)
    ereturn scalar max_gradient = `gmax'
    * converged: ml maximize converged and the gradient is below 1e-10;
    * ic: ml maximize's iterations (the polish steps are counted apart)
    ereturn scalar converged = (`conv0' == 1 & `gmax' < 1e-10)
    ereturn scalar ic = `ic0'
    ereturn scalar polish_steps = `polish_steps'
end

* Replay: ordgen [, or]; or exponentiates every equation (e(k_eform)), the
* constants included, as gologit2, or does
capture program drop ordgen
program define ordgen
    version 19
    syntax [, or]
    if "`e(cmd)'" != "ordgen" error 301
    if "`or'" != "" ml display, eform(Odds ratio)
    else ml display
end

* the cases' weights and vce: sets locals in the caller through c_local
capture program drop casew
program define casew
    args cs
    local pw = strpos("`cs'", "pw_") > 0
    c_local wexp = cond(`pw', "[pweight = w]", "")
    c_local wsum = cond(`pw', "[aweight = w]", "")
    c_local wvar = cond(`pw', "w", "")
    local vce "vce(oim)"
    if strpos("`cs'", "robust") local vce "vce(robust)"
    if strpos("`cs'", "cluster") local vce "vce(cluster cluster_id)"
    c_local vce "`vce'"
end

* fracreg's model-based variance as e(V) (script 39's fr_repost_mb)
capture program drop fr_repost_mb
program define fr_repost_mb, eclass
    tempname VM
    matrix `VM' = e(V_modelbased)
    ereturn repost V = `VM'
    ereturn local vce "oim"
    ereturn local vcetype "OIM"
end

* fdfit <terms> <wexp> <vce>: first differences of every level column of the
* terms (fvrevar; z-free terms only), regress D.y on them with a constant,
* then the same b and V posted into regress of y on the terms over the
* differenced rows (ereturn repost), so that margins works on the level
* index (as 84_stata_panel_terms.do); the outcome is the global T_PY
capture program drop fdfit
program define fdfit, eclass
    args terms wexp vce
    quietly regress $T_PY `terms'
    local bn : colnames e(b)
    local nl 0
    local dv ""
    foreach b of local bn {
        tcanon `b'
        if "`r(kind)'" != "ok" | "`r(name)'" == "_cons" continue
        local ++nl
        local nm_`nl' "`r(name)'"
        * the drop first: it clears r(), and so fvrevar's r(varlist)
        capture drop FDL_`nl' FDD_`nl'
        quietly fvrevar `b'
        quietly generate double FDL_`nl' = `r(varlist)'
        quietly generate double FDD_`nl' = D.FDL_`nl'
        local dv "`dv' FDD_`nl'"
    }
    capture drop FDY
    quietly generate double FDY = D.$T_PY
    regress FDY `dv' `wexp', `vce'
    tempname BD VD BL VL
    matrix `BD' = e(b)
    matrix `VD' = e(V)
    local nfd = e(N)
    local dfs = e(df_r)
    capture drop fds
    quietly generate byte fds = e(sample)
    * the rows that enter a difference (a differenced row and the row before
    * it): the margins average over them (the owner's decision 4 of
    * 2026-11-15, 84's ame_all and mem_all)
    capture drop fdr
    quietly generate byte fdr = fds | (F.fds == 1)
    quietly regress $T_PY `terms' if fdr `wexp', `vce'
    matrix `BL' = 0 * e(b)
    matrix `VL' = 0 * e(V)
    local ln : colnames e(b)
    local kl : word count `ln'
    local pos ""
    forvalues i = 1/`kl' {
        local c : word `i' of `ln'
        tcanon `c'
        local src 0
        if "`r(kind)'" == "ok" & "`r(name)'" == "_cons" local src = colsof(`BD')
        else if "`r(kind)'" == "ok" {
            forvalues j = 1/`nl' {
                if "`nm_`j''" == "`r(name)'" local src = colnumb(`BD', "FDD_`j'")
            }
        }
        local pos "`pos' `src'"
    }
    forvalues i = 1/`kl' {
        local si : word `i' of `pos'
        if `si' == 0 continue
        matrix `BL'[1, `i'] = `BD'[1, `si']
        forvalues j = 1/`kl' {
            local sj : word `j' of `pos'
            if `sj' == 0 continue
            matrix `VL'[`i', `j'] = `VD'[`si', `sj']
        }
    }
    ereturn repost b = `BL' V = `VL'
    * the fit's N and df are the differences'
    ereturn scalar N = `nfd'
    ereturn scalar df_r = `dfs'
end

* the generated covariates of the model
capture program drop dggen
program define dggen
    quietly generate double lninc = ln(income)
    quietly generate double ihsw = asinh(wealth)
end

global DG_TERMS "x1 x2 i.f1 i.f2 lninc ihsw c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.lninc#c.x1 c.ihsw#c.ihsw"
global DG_VARS "x1 x2 f1 f2 income wealth"
global DG_TVMAP "lninc:income:log ihsw:wealth:ihs"
global DG_TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

* dgload <family>: the family's terms data, reloaded before each fit
* (Section 11.2), with the generated covariates
capture program drop dgload
program define dgload
    args fam
    use "validation/data/sim_terms_`fam'.dta", clear
    dggen
end

* dgcall <callback> <model> <link> <offvar>: the engine's setup, then the
* callback
capture program drop dgcall
program define dgcall
    args cb model link offvar
    dgm_setup `model' "`link'" "$DG_WVAR" "`offvar'" "$DG_VARS" "$DG_TVMAP"
    `cb'
    if "$DG_ONLY" != "" global DG_DONE 1
end

* dgskip: r(skip) 1 when the do-file is timing one model (global DG_ONLY,
* from the environment variable of the same name) and this fit is not that
* model's first case
capture program drop dgskip
program define dgskip, rclass
    local skip 0
    if "$DG_ONLY" != "" {
        if "$DG_ONLY" != "$T_MODEL" | "$DG_DONE" == "1" local skip 1
    }
    return scalar skip = `skip'
end

capture program drop dgfits
program define dgfits
    args cb
    local TOL "$DG_TOL"
    local T "$DG_TERMS"
    global T_SPEC dg
    global DG_A "."
    global DG_B "."
    global DG_NOLEV ""
    global DG_CNT ""
    * ------------------------------------------------------- linear (75)
    global T_FAM linear
    global T_MODEL ols
    global DG_EQS "-"
    global DG_STATS "1"
    global DG_PRED "-"
    global DG_MARG 1
    foreach cs in classical hc1 hc3 cluster pw_hc1 pw_cluster {
        display as text _n "================ dg ols `cs'"
        dgskip
        if r(skip) continue
        global T_CASE `cs'
        dgload ols
        casew `cs'
        global DG_WSUM "`wsum'"
        global DG_WVAR "`wvar'"
        local vce = cond("`cs'" == "classical", "vce(ols)", cond("`cs'" == "hc3", "vce(hc3)", cond(strpos("`cs'", "cluster"), "vce(cluster cluster_id)", "vce(robust)")))
        quietly regress y `T' `wexp', `vce'
        dgcall `cb' lin "" ""
    }
    * ---------------------------------------- binary, fractional (76, 79)
    foreach fam in binary fractional {
        global T_FAM `fam'
        local y = cond("`fam'" == "binary", "ybin", "yfrac")
        foreach model in logit probit {
            global T_MODEL `model'
            foreach cs in oim robust cluster pw_robust pw_cluster {
                display as text _n "================ dg `fam' `model' `cs'"
                dgskip
                if r(skip) continue
                global T_CASE `cs'
                dgload `fam'
                casew `cs'
                global DG_WSUM "`wsum'"
                global DG_WVAR "`wvar'"
                if "`fam'" == "binary" quietly `model' `y' `T' `wexp', `vce' `TOL' nolog
                else {
                    local v2 = cond("`vce'" == "vce(oim)", "vce(robust)", "`vce'")
                    quietly fracreg `model' `y' `T' `wexp', `v2' `TOL' nolog
                    if "`cs'" == "oim" fr_repost_mb
                }
                assert e(converged) == 1
                dgcall `cb' bern `model' ""
            }
        }
    }
    * ------------------------------------------------------- ordered (77)
    global T_FAM ordinal
    global DG_EQS "out1 out2 out3 out4"
    global DG_STATS "1 2 3 4"
    foreach model in ologit oprobit genlogit genprobit {
        global T_MODEL `model'
        local kind = cond(substr("`model'", 1, 3) == "gen", "gen", "po")
        local link = cond(strpos("`model'", "logit"), "logit", "probit")
        if "`kind'" == "gen" global DG_PRED "predict(pr*outcome(1)) predict(pr*outcome(2)) predict(pr*outcome(3)) predict(pr*outcome(4))"
        else global DG_PRED "predict(outcome(#1)) predict(outcome(#2)) predict(outcome(#3)) predict(outcome(#4))"
        foreach cs in oim robust cluster pw_robust pw_cluster {
            display as text _n "================ dg ordinal `model' `cs'"
            dgskip
            if r(skip) continue
            global T_CASE `cs'
            dgload ordinal
            casew `cs'
            global DG_WSUM "`wsum'"
            global DG_WVAR "`wvar'"
            if "`kind'" == "po" quietly `model' yord `T' `wexp', `vce' `TOL' nolog
            else quietly ordgen_fit yord `T' `wexp', model(npl) vary(x1) link(`link') `vce' tolopts(`TOL')
            assert e(converged) == 1
            dgcall `cb' `kind' `link' ""
        }
    }
    * --------------------------------------------------- multinomial (78)
    global T_FAM multinomial
    global DG_EQS "out1 out2 out3"
    global DG_STATS "1 2 3"
    global DG_PRED "predict(outcome(#1)) predict(outcome(#2)) predict(outcome(#3))"
    foreach model in mlogit mprobit {
        global T_MODEL `model'
        local ip = cond("`model'" == "mprobit", "intpoints(100)", "")
        global DG_MARG = cond("`model'" == "mprobit", "", "1")
        local mm = cond("`model'" == "mprobit", "mnp", "mnl")
        foreach cs in oim robust cluster pw_robust pw_cluster {
            display as text _n "================ dg multinomial `model' `cs'"
            dgskip
            if r(skip) continue
            global T_CASE `cs'
            dgload multinomial
            casew `cs'
            global DG_WSUM "`wsum'"
            global DG_WVAR "`wvar'"
            quietly `model' ymn `T' `wexp', baseoutcome(1) `vce' `ip' `TOL' nolog
            assert e(converged) == 1
            dgcall `cb' `mm' "" ""
        }
    }
    global DG_MARG 1
    * ------------------------------------------------------ count (80, 81)
    global DG_EQS "-"
    global DG_STATS "1"
    global DG_PRED "-"
    foreach model in poisson nb2 zip zinb {
        local fam = cond(substr("`model'", 1, 1) == "z", "zi", "count")
        global T_FAM `fam'
        global T_MODEL `model'
        local cmd = cond("`model'" == "nb2", "nbreg", "`model'")
        global DG_CNT `cmd'
        local y = cond("`fam'" == "zi", "yzi", "ycnt")
        local inf = cond("`fam'" == "zi", "inflate(x2 i.f1)", "")
        local mk = cond("`fam'" == "zi", "zi", "cnt")
        foreach cs in oim robust cluster pw_robust pw_cluster {
            display as text _n "================ dg `fam' `model' `cs'"
            dgskip
            if r(skip) continue
            global T_CASE `cs'
            dgload `fam'
            casew `cs'
            global DG_WSUM "`wsum'"
            global DG_WVAR "`wvar'"
            quietly `cmd' `y' `T' `wexp', `inf' exposure(months) `vce' `TOL' nolog
            assert e(converged) == 1
            dgcall `cb' `mk' logit months
        }
    }
    global DG_CNT ""
    * ------------------------------- Tobit, truncated, interval (82, 83)
    global DG_MARG ""
    foreach fam in tobit interval {
        local models = cond("`fam'" == "tobit", "tobit truncated", "intreg")
        global T_FAM = cond("`fam'" == "tobit", "limreg", "interval")
        foreach model of local models {
            global T_MODEL `model'
            local cases "oim robust cluster pw_robust pw_cluster"
            if "`model'" == "tobit" local cases "two_oim two_robust two_cluster two_pw_robust two_pw_cluster lower_oim upper_oim nzlow_oim nzlower_oim"
            if "`model'" == "truncated" local cases "lower_oim lower_robust lower_cluster lower_pw_robust lower_pw_cluster"
            global DG_STATS = cond("`model'" == "truncated", "xb pr e", "xb pr e ystar")
            global DG_EQS "$DG_STATS"
            global DG_PRED "$DG_STATS"
            foreach cs of local cases {
                display as text _n "================ dg `fam' `model' `cs'"
                dgskip
                if r(skip) continue
                global T_CASE `cs'
                dgload `fam'
                quietly generate double ta_none = .
                quietly generate double tb_none = .
                casew `cs'
                global DG_WSUM "`wsum'"
                global DG_WVAR "`wvar'"
                tempname BC
                if "`model'" == "tobit" {
                    * cases two (0 and 4), lower (0), upper (4); nzlow, a
                    * nonzero lower limit with an upper one (1 and 4), and
                    * nzlower, a nonzero lower limit only (1): the outcome
                    * max(ycens, 1), censored at 1
                    local lim = substr("`cs'", 1, strpos("`cs'", "_") - 1)
                    local nz = inlist("`lim'", "nzlow", "nzlower")
                    local nolo = ("`lim'" == "upper")
                    local noup = inlist("`lim'", "lower", "nzlower")
                    local lov = cond(`nz', "1", "0")
                    global DG_A = cond(`nolo', ".", "`lov'")
                    global DG_B = cond(`noup', ".", "4")
                    local llo = cond(`nolo', "", "ll(`lov')")
                    local lup = cond(`noup', "", "ul(4)")
                    quietly generate double yt = cond(`nz', max(ycens, 1), ycens)
                    * 85's lo_/hi_ bounds: censored at a limit the model has
                    quietly generate double lo_ = cond(yt <= `lov' & !`nolo', ., yt)
                    quietly generate double hi_ = cond(yt >= 4 & !`noup', ., yt)
                    quietly tobit yt `T' `wexp', `llo' `lup' `vce' `TOL'
                    matrix `BC' = e(b)
                    local cll = e(ll)
                    matrix `BC'[1, colsof(`BC')] = 0.5 * ln(`BC'[1, colsof(`BC')])
                    quietly limml yt `T' `wexp', lo(lo_) hi(hi_) ta(ta_none) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
                }
                else if "`model'" == "truncated" {
                    global DG_A "0"
                    global DG_B "."
                    quietly generate double ta_tr = 0
                    capture truncreg ytr `T' `wexp', ll(0) `vce' `TOL'
                    assert inlist(_rc, 0, 430)
                    matrix `BC' = e(b)
                    local cll = e(ll)
                    matrix `BC'[1, colsof(`BC')] = ln(`BC'[1, colsof(`BC')])
                    quietly limml ytr `T' `wexp' if !missing(ytr), lo(ytr) hi(ytr) ta(ta_tr) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
                }
                else {
                    global DG_A "0"
                    global DG_B "4"
                    quietly generate double yy = cond(missing(ylo), yhi, ylo)
                    capture intreg ylo yhi `T' `wexp', `vce' `TOL'
                    assert inlist(_rc, 0, 430)
                    matrix `BC' = e(b)
                    local cll = e(ll)
                    quietly limml yy `T' `wexp', lo(ylo) hi(yhi) ta(ta_none) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
                }
                display as result "  limml: converged " e(converged) ", standardized gradient " %9.3e e(std_gradient) ", ll against the command " %9.3e reldif(e(ll), `cll')
                assert e(converged) == 1 & reldif(e(ll), `cll') < 1e-8
                dgcall `cb' lim "" ""
            }
        }
    }
    global DG_A "."
    global DG_B "."
    global DG_MARG 1
    * --------------------------------------------------------- panel (84)
    global T_FAM panel
    global DG_EQS "-"
    global DG_STATS "1"
    global DG_PRED "-"
    global T_PY y
    foreach cs in pool_model pool_cluster pool_pw fe_model fe_cluster fe_pw fd_model fd_cluster fd_pw be_model re_model re_cluster {
        display as text _n "================ dg panel `cs'"
        local est = substr("`cs'", 1, strpos("`cs'", "_") - 1)
        local se = substr("`cs'", strpos("`cs'", "_") + 1, .)
        global T_MODEL `est'
        global T_CASE `cs'
        dgskip
        if r(skip) continue
        dgload panel
        quietly xtset id t
        local wexp = cond("`se'" == "pw", "[pweight = w]", "")
        global DG_WSUM = cond("`se'" == "pw", "[aweight = w]", "")
        global DG_WVAR = cond("`se'" == "pw", "w", "")
        local vce = cond("`se'" == "model", "", "vce(cluster id)")
        if "`est'" == "pool" quietly regress y `T' `wexp', `vce'
        if "`est'" == "fe" quietly xtreg y `T' `wexp', fe `vce'
        if "`est'" == "fd" quietly fdfit "`T'" "`wexp'" "`vce'"
        if "`est'" == "be" quietly xtreg y `T', be
        if "`est'" == "re" quietly xtreg y `T', re sa `vce'
        * first differences: e(sample) of fdfit's reposted fit is the rows
        * that enter a difference, over which the effects average (84's
        * ame_all, the owner's decision 4 of 2026-11-15); no predicted levels
        * (V0-E)
        global DG_NOLEV = cond("`est'" == "fd", "1", "")
        dgcall `cb' lin "" ""
        global DG_NOLEV ""
    }
end

* dgbundled <callback>: the bundled-data cases (the owner's decision of
* 2026-11-21, recorded in DIAGNOSTICS_SPEC.md Section 11.2): each analysis's
* README example, main effects only, with its default model and link, at the
* model-based SEs and at the analysis's default SE type when that differs.
* T_SPEC is bundled; the callback also reads
*   DG_C1, DG_C2   the first and second covariates (the margins plot's axis
*                  and the effect plot's focal; the effect plot's moderator)
*   DG_COVS        every covariate (the elasticities)
* The data: validation/data/sim_<analysis>.dta (committed). Each fit reloads
* its data.
capture program drop dgbload
program define dgbload
    args f
    use "validation/data/sim_`f'.dta", clear
end
capture program drop dgbundled
program define dgbundled
    args cb
    local TOL "$DG_TOL"
    global T_SPEC bundled
    global DG_TVMAP ""
    global DG_A "."
    global DG_B "."
    global DG_NOLEV ""
    global DG_CNT ""
    global DG_MARG ""
    global DG_WSUM ""
    global DG_WVAR ""
    global DG_C1 x1
    global DG_C2 x2
    global DG_COVS "x1 x2"
    global DG_VARS "x1 x2 f1"
    local T "x1 x2 i.f1"
    global DG_EQS "-"
    global DG_STATS "1"
    * linear: classical and Robust (HC1), the default
    global T_FAM linear
    global T_MODEL ols
    foreach cs in classical hc1 {
        display as text _n "================ bundled ols `cs'"
        global T_CASE `cs'
        dgbload ols
        local vce = cond("`cs'" == "classical", "vce(ols)", "vce(robust)")
        quietly regress y `T', `vce'
        dgcall `cb' lin "" ""
    }
    * binary logit: model-based, the default
    global T_FAM binary
    global T_MODEL logit
    global T_CASE oim
    display as text _n "================ bundled binary logit oim"
    dgbload binary
    quietly logit ybin `T', `TOL' nolog
    assert e(converged) == 1
    dgcall `cb' bern logit ""
    * fractional logit: model-based and robust, the default
    global T_FAM fractional
    foreach cs in oim robust {
        display as text _n "================ bundled fractional logit `cs'"
        global T_CASE `cs'
        dgbload fractional
        quietly fracreg logit stock_share `T', vce(robust) `TOL' nolog
        assert e(converged) == 1
        if "`cs'" == "oim" fr_repost_mb
        dgcall `cb' bern logit ""
    }
    * ordered logit (y_ord, five categories): model-based, the default
    global T_FAM ordinal
    global T_MODEL ologit
    global T_CASE oim
    global DG_EQS "out1 out2 out3 out4 out5"
    global DG_STATS "1 2 3 4 5"
    display as text _n "================ bundled ordinal ologit oim"
    dgbload ordinal
    quietly ologit y_ord `T', `TOL' nolog
    assert e(converged) == 1
    dgcall `cb' po logit ""
    * multinomial logit (mode_code, base 1 the smallest): model-based
    global T_FAM multinomial
    global T_MODEL mlogit
    global DG_EQS "out1 out2 out3 out4"
    global DG_STATS "1 2 3 4"
    display as text _n "================ bundled multinomial mlogit oim"
    dgbload multinomial
    quietly mlogit mode_code `T', baseoutcome(1) `TOL' nolog
    assert e(converged) == 1
    dgcall `cb' mnl "" ""
    global DG_EQS "-"
    global DG_STATS "1"
    * count: Poisson and ZIP model-based and robust (the default); NB2 and
    * ZINB model-based (the default)
    foreach model in poisson nb2 zip zinb {
        local fam = cond(substr("`model'", 1, 1) == "z", "zi", "count")
        global T_FAM `fam'
        global T_MODEL `model'
        local cmd = cond("`model'" == "nb2", "nbreg", "`model'")
        global DG_CNT `cmd'
        local y = cond("`fam'" == "zi", "late_payments_zi", "late_payments")
        local inf = cond("`fam'" == "zi", "inflate(x2 i.f1)", "")
        local mk = cond("`fam'" == "zi", "zi", "cnt")
        local cases = cond(inlist("`model'", "poisson", "zip"), "oim robust", "oim")
        foreach cs of local cases {
            display as text _n "================ bundled `fam' `model' `cs'"
            global T_CASE `cs'
            dgbload count
            quietly `cmd' `y' `T', `inf' exposure(months_observed) vce(`cs') `TOL' nolog
            assert e(converged) == 1
            dgcall `cb' `mk' logit months_observed
        }
    }
    global DG_CNT ""
    * the Tobit family, model-based (the default), polished by limml
    global T_CASE oim
    foreach model in tobit truncated intreg {
        global T_MODEL `model'
        global T_FAM = cond("`model'" == "intreg", "interval", "limreg")
        global DG_STATS = cond("`model'" == "truncated", "xb pr e", "xb pr e ystar")
        global DG_EQS "$DG_STATS"
        display as text _n "================ bundled $T_FAM `model' oim"
        local f = cond("`model'" == "truncated", "truncated", "tobit")
        dgbload `f'
        quietly generate double ta_none = .
        quietly generate double tb_none = .
        tempname BC
        if "`model'" == "tobit" {
            global DG_A "0"
            global DG_B "15"
            quietly generate double lo_ = cond(contrib_pct <= 0, ., contrib_pct)
            quietly generate double hi_ = cond(contrib_pct >= 15, ., contrib_pct)
            quietly tobit contrib_pct `T', ll(0) ul(15) `TOL'
            matrix `BC' = e(b)
            local cll = e(ll)
            matrix `BC'[1, colsof(`BC')] = 0.5 * ln(`BC'[1, colsof(`BC')])
            quietly limml contrib_pct `T', lo(lo_) hi(hi_) ta(ta_none) tb(tb_none) tolopts(`TOL') from(`BC')
        }
        else if "`model'" == "truncated" {
            global DG_A "250"
            global DG_B "."
            quietly generate double ta_tr = 250
            capture truncreg assets_k `T', ll(250) `TOL'
            assert inlist(_rc, 0, 430)
            matrix `BC' = e(b)
            local cll = e(ll)
            matrix `BC'[1, colsof(`BC')] = ln(`BC'[1, colsof(`BC')])
            quietly limml assets_k `T', lo(assets_k) hi(assets_k) ta(ta_tr) tb(tb_none) tolopts(`TOL') from(`BC')
        }
        else {
            global DG_A "0"
            global DG_B "15"
            quietly generate double yy = cond(missing(contrib_lo), contrib_hi, contrib_lo)
            capture intreg contrib_lo contrib_hi `T', `TOL'
            assert inlist(_rc, 0, 430)
            matrix `BC' = e(b)
            local cll = e(ll)
            quietly limml yy `T', lo(contrib_lo) hi(contrib_hi) ta(ta_none) tb(tb_none) tolopts(`TOL') from(`BC')
        }
        display as result "  limml: converged " e(converged) ", standardized gradient " %9.3e e(std_gradient) ", ll against the command " %9.3e reldif(e(ll), `cll')
        assert e(converged) == 1 & reldif(e(ll), `cll') < 1e-8
        dgcall `cb' lim "" ""
    }
    global DG_A "."
    global DG_B "."
    global DG_EQS "-"
    global DG_STATS "1"
    * panel: fixed effects (the default), model-based and clustered by unit
    * (the default)
    global T_FAM panel
    global T_MODEL fe
    global DG_C1 income_k
    global DG_C2 debt_ratio
    global DG_COVS "income_k debt_ratio educ_yrs"
    global DG_VARS "income_k debt_ratio educ_yrs employment region"
    foreach cs in fe_model fe_cluster {
        display as text _n "================ bundled panel `cs'"
        global T_CASE `cs'
        dgbload panel
        quietly xtset household year
        local vce = cond("`cs'" == "fe_model", "", "vce(cluster household)")
        quietly xtreg savings_pct income_k debt_ratio educ_yrs i.employment i.region, fe `vce'
        dgcall `cb' lin "" ""
    }
    global DG_VARS "x1 x2 f1 f2 income wealth"
    global DG_TVMAP "lninc:income:log ihsw:wealth:ihs"
end
