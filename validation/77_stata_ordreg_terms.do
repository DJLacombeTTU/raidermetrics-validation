* 77_stata_ordreg_terms.do
*
* The Stata references for Ordered Regression with terms (INTERACTIONS_SPEC.md,
* Section 9.2, pipeline 77): proportional odds (ologit, oprobit) and the
* generalized model with one-coefficient terms (decision 4: only main effects
* vary; here x2) on sim_terms_ordinal, under every SE type of the analysis,
* unweighted and with [pweight = w]; the Brant test per column and overall
* (X1-C); the edge cases of Section 12 that have a numeric result; and
* gologit2 3.2.8 with a product, recorded for 1.3.0 only. It runs once: its
* file is a reference file, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\77_stata_ordreg_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: SPost13's brant and gologit2 3.2.8, read from the ado folder of
* validation/stata_ado_lib.do and checked against their recorded SHA-256
* (rm_check_ado). Shared programs: validation/terms_stata_lib.do,
* terms_stata_mata.do and terms_stata_mi.do (the generalized models'
* margins in Mata). The
* generalized model's ml programs (ordgen_lf2, ordgen_p, ordgen_fit, ordgen)
* are script 22's, copied unchanged except in ordgen_fit: its xcons()
* option, which adds constraints already defined (the LR tests' zero
* constraints), and its skip of a product's base or omitted columns
* (2o.f1#1b.f2) when it constrains the parallel columns.
*
* Reads   <datadir>/sim_terms_ordinal.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_ordreg.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 77_stata_ordreg_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Models: ologit, oprobit (ologit and oprobit at tolerance(1e-14)
* ltolerance(1e-14) nrtolerance(1e-14)); genlogit, genprobit (ordgen_fit,
* model npl, vary(x2): x2 has a coefficient per threshold, every other
* column, the products and the square included, one; ml at the same
* tolerances, polished as in script 22). The main model: yord on
* terms_stata_lib.do's local main. Cases: oim, robust, cluster, pw_robust,
* pw_cluster (as script 76). Blocks, each case:
*   coef         r(table) and e(V); the generalized model's every equation
*                (eq1 .. eq3), as ordgen posts them
*   fit          N, N_clust, ll
*   ratio        logit links: the odds ratios (ologit, or; ordgen, or)
*   ame ... dif_f1_x2   tmain_margins for each outcome j = 1 .. 4 (eq
*                out<j>; predict(outcome(#j)) after ologit and oprobit,
*                predict(pr outcome(j)) after ordgen). For the generalized
*                models the blocks are computed with their Jacobians from
*                the analytic derivatives in Mata (terms_stata_mi.do's
*                tmi_main): margins' numerical dydx() is about 1e-8 off,
*                which fails the decision rule on outcome 2's small effects
*                (X1 Stage A; the owner's decision 1 of 2026-11-15, 82's
*                precedent); margins' own are posted as x_<block>,
*                cross-checks, not references
*   tterm, tvar  each term and each variable with all its terms (Section
*                3.9): LR under oim (tlr; constraints: every equation for x2,
*                the first for a one-coefficient column), Wald otherwise
*   brant        ologit, oim (unweighted): the Brant test by its formula
*                (Brant 1990), computed here from the three binary logits of
*                1(yord > j) fitted at tolerance(1e-14): each column's chi2 on
*                2 df and the overall chi2 on 2k df (X1-C)
*   x_brant      SPost13's brant, detail on the same fit, reported (not
*                judged): it fits its logits at logit's default tolerance
* No turning points: the category probabilities are not monotone in the
* index (decision 10; turning_point_not_monotone, T25).
* The edge cases (Section 12; terms_stata_lib.do's e_<case>), under oim and
* cluster (t08 under pw_robust and pw_cluster), for ologit and oprobit, with
* coef, fit and tedge_margins for each outcome; t24 also the turning point of
* x6 in the index, as the other families' references have it.
*   beh_gologit2 gologit2 yord on the main model with autofit: its return
*                code and the counts of parallel and varying columns (the
*                lists go to the log), recorded for 1.3.0 (not judged)
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
* script 74a's data: in the same folder when RAIDERMETRICS_REF_DIR is set
global T_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_terms_ordreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_ordreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/77_stata_ordreg_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
include validation/stata_ado_lib.do
rm_check_ado gologit2 `sha_gologit2' `adodir'
rm_check_ado brant 85c707ca157e57cb95429c0df4b84945805884327c4de6e5250b9c492b37733f `adodir'
which ologit
which oprobit
which brant
which gologit2
include validation/terms_stata_lib.do
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do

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


* ------------------------------------------------ the Brant test by formula
* brant_formula <xvars>: after ologit (unweighted, OIM) on the plain
* variables xvars (one per estimated column), the Brant test by its formula:
* the three binary logits of 1(yord > j) at the tolerances above, their
* predicted P(y > j), and in Mata the covariance of the stacked slopes,
* Var(b_j, b_l) = (Z'W_jj Z)^-1 (Z'W_jl Z) (Z'W_ll Z)^-1 with W_jl = diag{p_l
* (1 - p_j)}, j <= l (Brant 1990; brant.ado's construction), then the Wald
* statistics of b_1 = b_2 = b_3 for each column and for all. Returns
* r(B): a (k + 1) x 2 matrix of chi2 and df, the overall test last.
capture program drop brant_formula
program define brant_formula, rclass
    args xvars tol
    tempvar touse
    quietly generate byte `touse' = e(sample)
    local k : word count `xvars'
    tempname BB
    forvalues j = 1/3 {
        tempvar yj p`j'
        quietly generate byte `yj' = yord > `j' if `touse'
        quietly logit `yj' `xvars' if `touse', `tol'
        assert e(converged) == 1
        quietly predict double `p`j'' if `touse', pr
        matrix `BB' = nullmat(`BB'), e(b)'
        local pvars "`pvars' `p`j''"
    }
    mata: brant_mata("`xvars'", "`pvars'", "`touse'", "`BB'")
    return matrix B = BRANT_OUT
end
mata:
void brant_mata(string scalar xv, string scalar pv, string scalar tv, string scalar bm)
{
    real matrix X, Z, P, B, V, D, Dm, Ainv, out
    real scalar n, k, E, j, l, a, b, v
    real colvector bs, keep
    X = st_data(., tokens(xv), tv)
    P = st_data(., tokens(pv), tv)
    B = st_matrix(bm)
    n = rows(X); k = cols(X); E = cols(P)
    Z = (X, J(n, 1, 1))
    V = J(E * (k + 1), E * (k + 1), 0)
    Ainv = J(E * (k + 1), k + 1, 0)
    for (j = 1; j <= E; j++) {
        Ainv[|(j - 1) * (k + 1) + 1, 1 \ j * (k + 1), k + 1|] = invsym(quadcross(Z, P[., j] :* (1 :- P[., j]), Z))
    }
    for (j = 1; j <= E; j++) {
        for (l = 1; l <= E; l++) {
            a = min((j, l)); b = max((j, l))
            V[|(j - 1) * (k + 1) + 1, (l - 1) * (k + 1) + 1 \ j * (k + 1), l * (k + 1)|] =
                Ainv[|(j - 1) * (k + 1) + 1, 1 \ j * (k + 1), k + 1|] * quadcross(Z, P[., b] :* (1 :- P[., a]), Z) *
                Ainv[|(l - 1) * (k + 1) + 1, 1 \ l * (k + 1), k + 1|]
        }
    }
    keep = J(0, 1, .)
    for (j = 1; j <= E; j++) keep = keep \ ((j - 1) * (k + 1) :+ (1::k))
    bs = vec(B[|1, 1 \ k, E|])
    V = V[keep, keep]
    D = J(0, E * k, .)
    for (j = 2; j <= E; j++) {
        Dm = J(k, E * k, 0)
        Dm[|1, 1 \ k, k|] = I(k)
        Dm[|1, (j - 1) * k + 1 \ k, j * k|] = -I(k)
        D = D \ Dm
    }
    out = J(k + 1, 2, .)
    for (v = 1; v <= k; v++) {
        // rows v, v + k, ..: Mata's range(v, rows(D), k) is not that
        Dm = D[v :+ k :* (0::(E - 2)), .]
        out[v, 1] = (Dm * bs)' * invsym(Dm * V * Dm') * (Dm * bs)
        out[v, 2] = E - 1
    }
    out[k + 1, 1] = (D * bs)' * invsym(D * V * D') * (D * bs)
    out[k + 1, 2] = (E - 1) * k
    st_matrix("BRANT_OUT", out)
}
end

* --------------------------------------------------------------- the fits
use "$T_DATADIR/sim_terms_ordinal.dta", clear
global T_FAM ordinal

capture program drop fitpost
program define fitpost
    args keepeq
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V' `keepeq'
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    tp fit "" "" "" ll e(ll)
    assert e(converged) == 1
end

* every outcome's margins: the prediction option for outcome j
capture program drop ordmargins
program define ordmargins
    args kind wsum e
    forvalues j = 1/4 {
        local pr "predict(outcome(#`j'))"
        if "`kind'" == "gen" local pr "predict(pr outcome(`j'))"
        if "`e'" == "" tmain_margins "`wsum'" "out`j'" "`pr'"
        else tedge_margins `e' "`wsum'" "out`j'" "`pr'"
    }
end

foreach model in ologit oprobit genlogit genprobit {
    global T_MODEL `model'
    local kind = cond(substr("`model'", 1, 3) == "gen", "gen", "po")
    local link = cond(strpos("`model'", "logit"), "logit", "probit")
    foreach cs in oim robust cluster pw_robust pw_cluster {
        display as text _n "================ `model' main `cs'"
        global T_CASE `cs'
        global T_SPEC main
        local wexp ""
        local wsum ""
        if substr("`cs'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wsum "[aweight = w]"
        }
        local vce "vce(oim)"
        if inlist("`cs'", "robust", "pw_robust") local vce "vce(robust)"
        if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
        local wvar = cond(substr("`cs'", 1, 3) == "pw_", "w", "")
        if "`kind'" == "po" {
            global T_LREQ ""
            global T_VARY ""
            global T_CONSOPT ""
            local fitcmd "`model' yord `main' `wexp', `vce' `TOL' nolog"
            `fitcmd'
            fitpost
            if "`link'" == "logit" {
                tempname T
                quietly ologit, or
                matrix `T' = r(table)
                tpcoef ratio `T'
            }
        }
        else {
            global T_LREQ "eq1 eq2 eq3"
            global T_VARY "x2"
            global T_CONSOPT "xcons"
            local fitcmd "ordgen_fit yord `main' `wexp', model(npl) vary(x2) link(`link') `vce' tolopts(`TOL')"
            `fitcmd'
            fitpost keepeq
            if "`link'" == "logit" {
                tempname T
                quietly ordgen, or
                matrix `T' = r(table)
                tpcoef ratio `T' "" keepeq
            }
        }
        ordmargins `kind' "`wsum'"
        if "`kind'" == "gen" {
            * the references in Mata; margins' own results as x_ cross-checks
            tmi_xcheck ame mem pm_f1 pm_f2 cme_x1_x2 dif_x1_x2 cmeu_x1_x2 difu_x1_x2 cme_x1_treat dif_x1_treat cme_x2_f1 dif_x2_f1 cme_f1_f2 dif_f1_f2 cme_f1_x2 dif_f1_x2
            tmi_setup gen `link' "`wvar'" ""
            forvalues j = 1/4 {
                tmi_main "out`j'" `j' "`wsum'"
            }
        }
        local lr = cond("`cs'" == "oim", "lr", "wald")
        tmain_tests `lr' "`fitcmd'"
        if "`model'" == "ologit" & "`cs'" == "oim" {
            * the Brant test by its formula, on one plain variable per
            * estimated column of the ologit fit
            local bn : colnames e(b)
            local bq : coleq e(b)
            local xv ""
            local xn ""
            local j = 0
            foreach b of local bn {
                local ++j
                local q : word `j' of `bq'
                if "`q'" == "/" continue
                tcanon `b'
                if "`r(kind)'" != "ok" continue
                local nm "`r(name)'"
                quietly fvrevar `b'
                local xv "`xv' `r(varlist)'"
                local xn "`xn' `nm'"
            }
            brant_formula "`xv'" "`TOL'"
            tempname BR
            matrix `BR' = r(B)
            local kk : word count `xn'
            * the values go to tp as scalars: its arguments are split at spaces
            tempname st pv dfv
            forvalues v = 1/`=`kk' + 1' {
                local nm : word `v' of `xn'
                if `v' == `kk' + 1 local nm "_all"
                scalar `st' = `BR'[`v',1]
                scalar `dfv' = `BR'[`v',2]
                scalar `pv' = chi2tail(`dfv', `st')
                tp brant "" "`nm'" "" stat `st'
                tp brant "" "`nm'" "" df `dfv'
                tp brant "" "`nm'" "" p `pv'
            }
            * SPost13's brant on the same fit: reported only
            quietly `fitcmd'
            capture noisily brant, detail
            if _rc == 0 {
                tempname IV
                matrix `IV' = r(ivtests)
                local rn : rownames `IV'
                forvalues v = 1/`=rowsof(`IV')' {
                    local nm : word `v' of `rn'
                    tcanon `nm'
                    tp x_brant "" "`r(name)'" "" stat `IV'[`v',1]
                }
                tp x_brant "" "_all" "" stat r(chi2)
            }
            else tp x_brant "" "" "" rc _rc
        }
    }
    if "`kind'" == "po" {
        global T_LREQ ""
        global T_VARY ""
        global T_CONSOPT ""
        foreach e of local edges {
            local cases "oim cluster"
            if "`e'" == "t08" local cases "pw_robust pw_cluster"
            foreach cs of local cases {
                display as text _n "================ `model' `e' `cs'"
                global T_CASE `cs'
                global T_SPEC `e'
                local wexp ""
                local wsum ""
                if substr("`cs'", 1, 3) == "pw_" {
                    local wexp "[pweight = w]"
                    local wsum "[aweight = w]"
                }
                local vce "vce(oim)"
                if "`cs'" == "pw_robust" local vce "vce(robust)"
                if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
                `model' yord `e_`e'' `wexp', `vce' `TOL' nolog
                fitpost
                ordmargins po "`wsum'" `e'
                if "`e'" == "t24" tturn tp_x6 x6 x6 c.x6#c.x6
            }
        }
    }
}

* gologit2 3.2.8 with a product, autofit (recorded for 1.3.0, not judged)
global T_MODEL gologit2
global T_CASE oim
global T_SPEC main
capture noisily gologit2 yord `main', autofit nolog
local rc = _rc
tp beh_gologit2 "" "" "" rc `rc'
if `rc' == 0 {
    local npl : word count `e(plvars)'
    local nnpl : word count `e(nplvars)'
    tp beh_gologit2 "" "" "" n_pl `npl'
    tp beh_gologit2 "" "" "" n_npl `nnpl'
    display as text "gologit2 autofit: parallel `e(plvars)'"
    display as text "gologit2 autofit: varying `e(nplvars)'"
}

tsave "`refdir'/stata_terms_ordreg.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
