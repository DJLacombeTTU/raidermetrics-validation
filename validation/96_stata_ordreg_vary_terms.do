* 96_stata_ordreg_vary_terms.do
*
* The Stata references for products and squares that vary across thresholds
* in the generalized ordered model (EXTENSIONS_SPEC.md, Section 7.1,
* pipeline 96): the model fitted by script 22's ordgen ml programs (lf2,
* the analytic evaluator), with a varying product whose components are
* parallel, varying components with a parallel product, all three varying,
* a varying factor x covariate product and a varying square, on
* sim_terms_ordinal (script 74a), logit and probit, under every SE type of
* the analysis, unweighted and with [pweight = w]; the margins of every
* category in Mata; the test of the constraints; the term and variable
* tests; gologit2 3.2.8 and margins as reported cross-checks (decision 10);
* and edge row Y12, negative fitted probabilities. It runs once: its file is
* a reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\96_stata_ordreg_vary_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: gologit2 3.2.8, read from the ado folder of
* validation/stata_ado_lib.do and checked against its recorded SHA-256
* (rm_check_ado), for the reported cross-checks only. Shared programs:
* validation/terms_stata_lib.do, terms_stata_mata.do and terms_stata_mi.do
* (the generalized model's margins in Mata), included unchanged. The ml
* programs ordgen_lf2, ordgen_p, ordgen_fit and ordgen are do-file 77's
* copies of script 22's, copied here unchanged (77's xcons() option and its
* skip of a product's base or omitted columns included).
*
* Reads   <datadir>/sim_terms_ordinal.dta (script 74a); <datadir> the folder named
*         by RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data;
*         and validation/data/sim_ordinal.dta (script 20; edge row Y12)
* Writes  <refdir>/stata_ordreg_vary_terms.dta, <refdir> the folder named by
*         the environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log, 96_stata_ordreg_vary_terms.log,
*         to validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Models genlogit and genprobit (ordgen_fit, model npl, vary(): the columns
* named have a coefficient per threshold, every other column one), ml at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), polished as in
* script 22. Specs (terms; varying columns), Y0's B1 cases:
*   g1   x1 x2 c.x1#c.x2 i.f1; c.x1#c.x2 (the product varies, its components
*        are parallel)
*   g2   x1 x2 c.x1#c.x2 i.f1; x1 x2 (the components vary, the product is
*        parallel)
*   g3   x1 x2 c.x1#c.x2 i.f1; x1 x2 c.x1#c.x2
*   g4   x1 x2 i.f1 i.f1#c.x2; 2.f1#c.x2 3.f1#c.x2 (a factor x covariate
*        product, its level columns varying)
*   g5   x1 c.x1#c.x1 x2 i.f1; c.x1#c.x1 (a square)
* each under oim, robust, cluster, pw_robust, pw_cluster. Blocks:
*   coef, fit    r(table) and e(V), every equation (eq1 .. eq3); N, N_clust, ll
*   ratio        the logit link's odds ratios (ordgen, or)
*   ame, mem     every covariate and non-reference factor level, on each
*                category's probability (eq out<j>), at the data and at the
*                means, in Mata (terms_stata_mi.do): margins' numerical
*                dydx() is about 1e-8 off (X1-F)
*   mem_at       the base covariates' weighted means and the factor levels'
*                weighted shares over e(sample)
*   pm_f1        f1's predictive margins, each category
*   cme_/dif_    g1, g2, g3 cme_x1_x2 at x2's default values (mod_x2); g4
*                cme_x2_f1; and their differences
*   ctest        the test of the constraints that the varying columns'
*                coefficients are equal across thresholds: LR against the
*                proportional odds fit (ologit or oprobit at the same
*                tolerances) under oim, Wald otherwise
*   tterm, tvar  each term and each variable with all its terms: LR under oim
*                (terms_stata_lib.do's tlr; a varying column constrained in
*                every equation, a parallel one in the first), Wald otherwise
*   x_ame        margins' own AMEs after ordgen (reported)
*   x_gcoef, x_gfit, x_game   gologit2 with npl() of the varying columns
*                (logit, oim): its coefficients, log likelihood and margins'
*                AMEs (reported, not judged; a factor product spelled out by
*                level, as gologit2 requires: Y0, B1, G4 against G4b)
* Edge row Y12 (EXTENSIONS_SPEC.md, Section 8.3): the first 300 rows of
* sim_ordinal, y_ord on x1 x2 c.x1#c.x2 i.f1, every column varying (Y0's H1),
* genlogit under oim: coef, fit, and negp: the number of rows used with a
* negative fitted probability for some category (n_neg) and the smallest
* fitted probability (min_p).
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
global T_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_ordreg_vary_terms.dta"
if _rc == 0 {
    display as error "`refdir'/stata_ordreg_vary_terms.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/96_stata_ordreg_vary_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
include validation/stata_ado_lib.do
rm_check_ado gologit2 `sha_gologit2' `adodir'
which ologit
which oprobit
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

* --------------------------------------------------------------- the fits
use "$T_DATADIR/sim_terms_ordinal.dta", clear
global T_FAM ordinal

capture program drop fitpost
program define fitpost
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V' keepeq
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    tp fit "" "" "" ll e(ll)
    assert e(converged) == 1
end

* t96_vterms <var> <terms>: r(terms), the terms of a list that contain the
* variable
capture program drop t96_vterms
program define t96_vterms, rclass
    args v terms
    local out ""
    foreach t of local terms {
        local hit 0
        local parts = subinstr("`t'", "#", " ", .)
        foreach p of local parts {
            local u "`p'"
            if substr("`u'", 1, 2) == "i." | substr("`u'", 1, 2) == "c." local u = substr("`u'", 3, .)
            if "`u'" == "`v'" local hit 1
        }
        if `hit' local out "`out' `t'"
    }
    return local terms = trim("`out'")
end

* t96_margins <covs> <facs> <wsum> <cme> <J>: the Mata blocks for each
* category j (eq out<j>): ame and mem (each covariate; each non-reference
* level of f1 against level 1), pm_f1, the spec's conditional effects; and
* mem_at once
capture program drop t96_margins
program define t96_margins
    args covs facs wsum cme J
    forvalues j = 1/`J' {
        foreach mode in data means {
            local it ""
            local nm ""
            foreach v of local covs {
                local it "`it';cov|`v'|`mode'|-"
                local nm "`nm' `v'|"
            }
            foreach f of local facs {
                quietly levelsof `f' if e(sample), local(lv)
                local ref : word 1 of `lv'
                foreach l of local lv {
                    if `l' == `ref' continue
                    local it "`it';dc|`f'=`l'=`ref'|`mode'|-"
                    local nm "`nm' `l'.`f'|"
                }
            }
            local blk = cond("`mode'" == "data", "ame", "mem")
            tmi_block `blk' "out`j'" `j' "`it'" "`nm'"
        }
        foreach f of local facs {
            quietly levelsof `f' if e(sample), local(lv)
            local it ""
            local nm ""
            foreach l of local lv {
                local it "`it';pm|`f'=`l'|data|-"
                local nm "`nm' `l'.`f'|"
            }
            tmi_block pm_`f' "out`j'" `j' "`it'" "`nm'"
        }
        if "`cme'" == "cme_x1_x2" {
            tmoder x2 "`wsum'"
            local lo = trim(string(r(lo), "%24.17g"))
            local m = trim(string(r(m), "%24.17g"))
            local hi = trim(string(r(hi), "%24.17g"))
            if `j' == 1 {
                tp mod_x2 "" x2 at1 value `lo'
                tp mod_x2 "" x2 at2 value `m'
                tp mod_x2 "" x2 at3 value `hi'
            }
            local it ";cov|x1|data|x2=`lo';cov|x1|data|x2=`m';cov|x1|data|x2=`hi'"
            tmi_block cme_x1_x2 "out`j'" `j' "`it'" "x1|at1 x1|at2 x1|at3"
            tmi_block dif_x1_x2 "out`j'" `j' "`it'" "x1|at2vs1 x1|at3vs1" contrast
        }
        if "`cme'" == "cme_x2_f1" {
            local it ";cov|x2|data|f1=1;cov|x2|data|f1=2;cov|x2|data|f1=3"
            tmi_block cme_x2_f1 "out`j'" `j' "`it'" "x2|1.f1 x2|2.f1 x2|3.f1"
            tmi_block dif_x2_f1 "out`j'" `j' "`it'" "x2|2vs1.f1 x2|3vs1.f1" contrast
        }
    }
    foreach v of local covs {
        quietly summarize `v' if e(sample) `wsum'
        tp mem_at "" "`v'" "" at r(mean)
    }
    foreach f of local facs {
        quietly levelsof `f' if e(sample), local(lv)
        foreach l of local lv {
            tempvar ind
            quietly generate double `ind' = (`f' == `l')
            quietly summarize `ind' if e(sample) `wsum'
            tp mem_at "" "`l'.`f'" "" at r(mean)
            drop `ind'
        }
    }
end

* t96_ctest <lr> <vary> <terms> <link> <wexp>: the test of the constraints
* that each varying column's coefficients are equal across the thresholds:
* LR against the proportional odds fit (oim), Wald otherwise
capture program drop t96_ctest
program define t96_ctest
    args lr vary terms link wexp
    local nv : word count `vary'
    local E = e(k_cat) - 1
    if "`lr'" == "lr" {
        tempname llf
        scalar `llf' = e(ll)
        estimates store T96_FULL
        local po = cond("`link'" == "logit", "ologit", "oprobit")
        quietly `po' yord `terms' `wexp', $T96_TOL nolog
        assert e(converged) == 1
        tempname lrv pv
        scalar `lrv' = 2 * (`llf' - e(ll))
        local df = `nv' * (`E' - 1)
        scalar `pv' = chi2tail(`df', `lrv')
        ttest ctest "constraints" `lrv' `df' `pv'
        estimates restore T96_FULL
        estimates drop T96_FULL
    }
    else {
        local first 1
        foreach c of local vary {
            forvalues e = 2/`E' {
                if `first' quietly test ([eq1]`c' = [eq`e']`c')
                else quietly test ([eq1]`c' = [eq`e']`c'), accumulate
                local first 0
            }
        }
        ttest ctest "constraints" r(chi2) r(df) r(p)
    }
end

global T96_TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local specs "g1 g2 g3 g4 g5"
local t_g1 "x1 x2 c.x1#c.x2 i.f1"
local v_g1 "c.x1#c.x2"
local n_g1 "c.x1#c.x2"
local m_g1 "cme_x1_x2"
local t_g2 "x1 x2 c.x1#c.x2 i.f1"
local v_g2 "x1 x2"
local n_g2 "x1 x2"
local m_g2 "cme_x1_x2"
local t_g3 "x1 x2 c.x1#c.x2 i.f1"
local v_g3 "x1 x2 c.x1#c.x2"
local n_g3 "x1 x2 c.x1#c.x2"
local m_g3 "cme_x1_x2"
local t_g4 "x1 x2 i.f1 i.f1#c.x2"
local v_g4 "2.f1#c.x2 3.f1#c.x2"
local n_g4 "2.f1#c.x2 3.f1#c.x2"
local m_g4 "cme_x2_f1"
local t_g5 "x1 c.x1#c.x1 x2 i.f1"
local v_g5 "c.x1#c.x1"
local n_g5 "c.x1#c.x1"
local m_g5 ""
* gologit2's term lists: a factor x covariate product spelled out by level
local g_g4 "x1 x2 i.f1 2.f1#c.x2 3.f1#c.x2"

foreach model in genlogit genprobit {
    global T_MODEL `model'
    local link = cond("`model'" == "genlogit", "logit", "probit")
    foreach s of local specs {
        foreach cs in oim robust cluster pw_robust pw_cluster {
            display as text _n "================ `model' `s' `cs'"
            global T_CASE `cs'
            global T_SPEC `s'
            local wexp ""
            local wsum ""
            local wvar ""
            if substr("`cs'", 1, 3) == "pw_" {
                local wexp "[pweight = w]"
                local wsum "[aweight = w]"
                local wvar "w"
            }
            local vce "vce(oim)"
            if inlist("`cs'", "robust", "pw_robust") local vce "vce(robust)"
            if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
            global T_LREQ "eq1 eq2 eq3"
            global T_VARY "`v_`s''"
            global T_CONSOPT "xcons"
            local fitcmd "ordgen_fit yord `t_`s'' `wexp', model(npl) vary(`v_`s'') link(`link') `vce' tolopts(`TOL')"
            `fitcmd'
            fitpost
            if "`link'" == "logit" {
                tempname T
                quietly ordgen, or
                matrix `T' = r(table)
                tpcoef ratio `T' "" keepeq
            }
            local J = e(k_cat)
            if "`cs'" == "oim" {
                forvalues j = 1/`J' {
                    tmarg ame "out`j'" margins, dydx(*) predict(pr outcome(`j'))
                }
                tmi_xcheck ame
            }
            local covs "x1 x2"
            tmi_setup gen `link' "`wvar'" ""
            t96_margins "`covs'" "f1" "`wsum'" "`m_`s''" `J'
            local lr = cond("`cs'" == "oim", "lr", "wald")
            t96_ctest `lr' "`v_`s''" "`t_`s''" `link' "`wexp'"
            foreach t of local t_`s' {
                if "`lr'" == "lr" tlr tterm "`t'" "`t'" `"`fitcmd'"'
                else twald tterm "`t'" "`t'"
            }
            foreach v in x1 x2 f1 {
                t96_vterms `v' "`t_`s''"
                if "`lr'" == "lr" tlr tvar "`v'" "`r(terms)'" `"`fitcmd'"'
                else twald tvar "`v'" "`r(terms)'"
            }
            global T_LREQ ""
            global T_VARY ""
            global T_CONSOPT ""
            * gologit2 (logit, oim): reported cross-checks
            if "`link'" == "logit" & "`cs'" == "oim" {
                local gt "`t_`s''"
                if "`g_`s''" != "" local gt "`g_`s''"
                capture noisily gologit2 yord `gt', npl(`n_`s'') tolerance(1e-10) ltolerance(1e-12) nolog
                if _rc == 0 {
                    tempname T
                    quietly ereturn display
                    matrix `T' = r(table)
                    tpcoef x_gcoef `T' "" keepeq
                    tp x_gfit "" "" "" ll e(ll)
                    forvalues j = 1/`J' {
                        capture noisily tmarg x_game "out`j'" margins, dydx(*) predict(outcome(#`j'))
                    }
                }
                else tp x_gfit "" "" "" rc _rc
            }
        }
    }
}

* edge row Y12: negative fitted probabilities (Y0's H1)
use "validation/data/sim_ordinal.dta", clear
keep in 1/300
rename y_ord yord
global T_MODEL genlogit
global T_CASE oim
global T_SPEC y12
display as text _n "================ genlogit y12 oim"
ordgen_fit yord x1 x2 c.x1#c.x2 i.f1, model(full) link(logit) vce(oim) tolopts(`TOL')
fitpost
local J = e(k_cat)
tempvar mn
quietly generate double `mn' = .
forvalues j = 1/`J' {
    tempvar pj
    quietly predict double `pj' if e(sample), pr outcome(`j')
    quietly replace `mn' = min(`mn', `pj') if e(sample)
}
quietly count if `mn' < 0 & e(sample)
tp negp "" "" "" n_neg r(N)
quietly summarize `mn' if e(sample), meanonly
tp negp "" "" "" min_p r(min)

tsave "`refdir'/stata_ordreg_vary_terms.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
