* 85_stata_transform.do
*
* The Stata references for log and inverse hyperbolic sine (IHS) terms
* (INTERACTIONS_SPEC.md, Section 9.2, pipeline 85). Stata has no
* transformation inside a model, so the transformed variables are generated
* (lninc = ln(income), ihsw = asinh(wealth), lnhrs = ln(hours)) and the chain
* rule is applied by hand (Section 1.3, exception 4).
*   Part A, transformed covariates in every family (spec tr): the model x1
*     i.f1 lninc ihsw lnhrs c.lninc#c.x1 c.ihsw#c.ihsw c.lnhrs#c.lnhrs on each
*     family's sim_terms data, for every model and case of its pipeline (75
*     to 84), at the same tolerances and polishing. Effects per unit of the
*     base variable (Section 3.2): margins' dydx() of the generated variable
*     with [aweight = w t'(x)], times sum(w t'(x)) / sum(w)
*     (terms_stata_lib.do's ttr_margins); the MEM at the hand-set point
*     at((mean) _all lninc = ln(mean income) ...), each generated variable's
*     effect times t'(mean); the Tobit family's by the Mata formulas of
*     terms_stata_mata.do, which take the transformation natively, and the
*     generalized ordered models' by those of terms_stata_mi.do (margins'
*     own blocks kept as x_<block> cross-checks; INTERACTIONS_SPEC.md, X1-F).
*     Truncated regression's LR refits by trlr (82's). First differences
*     have no pm_f1 (Section 4). Turning
*     points of the squared IHS and log covariates with sinh(tau) and exp(tau)
*     (Section 3.8).
*   Part B, the log and IHS outcome, Linear and Panel Regression (Sections
*     3.10, 3.11): the model x1 x2 treat i.f1 lninc c.x1#c.x2 i.f1#c.x2 on
*     ln(ypos) (spec logy), and x1 x2 treat i.f1 lninc ihsw c.x1#c.x2
*     i.f1#c.x2 on asinh(yihs) (spec ihsy) and on asinh(yihs / 100) (spec
*     ihsy100, the units check), every case of pipelines 75 and 84.
* It runs once: its file is a reference file, written without replace, and
* never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\85_stata_transform.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do; the
* generalized ordered model's ml programs are 77_stata_ordreg_terms.do's
* copy of script 22's (here again, with the same additions); trlr is
* 82_stata_limreg_terms.do's, copied unchanged; shared programs:
* validation/terms_stata_lib.do, terms_stata_mata.do and terms_stata_mi.do.
*
* Reads   <datadir>/sim_terms_<family>.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_transform.dta, <refdir> the folder named by
*         the environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log, 85_stata_transform.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Blocks of Part A, each case and prediction (eq): coef, fit, ratio (where
* the family has one), ame (x1, f1's levels), ame_income, ame_wealth,
* ame_hours, mem, pm_f1, cme_income_x1 and dif_income_x1 (income's effect at
* x1's default values), mod_income, cme_x1_income and dif_x1_income (x1's
* effect at income's default values on its own scale), tp_wealth, tp_hours,
* tterm, tvar (the family's LR or Wald tests). The family's own column for
* family, its pipeline's model and case names.
* Blocks of Part B, each case:
*   coef, fit
*   pct    (logy) the Percentage Effects (Section 3.10): x1, x2, treat: 100
*          times the AME on the log scale (margins, dydx(), the estimate and
*          SE times 100; t on e(df_r) after xtreg, fe and be); the levels of f1: the average over the rows of 100
*          (exp(Delta_i) - 1), Delta_i the row's discrete change in ln y, by
*          margins, expression() (b and se: margins reports z there, the
*          module t); income: the elasticity, the coefficient of lninc (b and
*          se), lninc entering only as ln(income)
*   elas   (ihsy, ihsy100) the elasticities at the means (Section 3.11;
*          Bellemare and Wichman): x1, x2, treat (in levels) delta mean(x)
*          sqrt(mean(y)^2 + 1) / mean(y); income (log) delta sqrt(...) /
*          mean(y); wealth (IHS) delta mean(x) / sqrt(mean(x)^2 + 1) sqrt(...)
*          / mean(y); the levels of f1, 100 [sinh(asinh(mean(y)) + Delta) /
*          mean(y) - 1]; delta and Delta the effects on the asinh scale at the
*          means (b1 + b12 mean(x2) and the like), by nlcom, with mean(y) and
*          mean(x) fixed (the weighted means of the estimation sample; for
*          ihsy100 the outcome's mean divided by 100)
*   units  (ihsy) for each elasticity: e1 (ihsy's), e100 (ihsy100's) and
*          change = 100 (e100 - e1) / |e1| (the absolute change when |e1| <
*          1e-8; OD-12)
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
capture confirm file "`refdir'/stata_terms_transform.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_transform.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/85_stata_transform.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
* the family "multinomial" is longer than the frame's str10: widened here,
* or the once-only checks (family == "$T_FAM") never match
frame T: recast str16 family
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do
local tvmap "lninc:income:log ihsw:wealth:ihs lnhrs:hours:log"

* tmi_tr <eq> <stat> <wsum>: tmata_tr's blocks for the multi-index models
* (the generalized ordered logit and probit), by terms_stata_mi.do's Mata
* formulas, after tmi_setup with T_MIVARS and T_TVMAP set
capture program drop tmi_tr
program define tmi_tr
    args eq stat wsum
    tmi_block ame "`eq'" `stat' ";cov|x1|data|-;dc|f1=2=1|data|-;dc|f1=3=1|data|-" "x1| 2.f1| 3.f1|"
    foreach x in income wealth hours {
        tmi_block ame_`x' "`eq'" `stat' ";cov|`x'|data|-" "`x'|"
    }
    tmi_block mem "`eq'" `stat' ";cov|x1|means|-;cov|income|means|-;cov|wealth|means|-;cov|hours|means|-;dc|f1=2=1|means|-;dc|f1=3=1|means|-" ///
        "x1| income| wealth| hours| 2.f1| 3.f1|"
    tmi_block pm_f1 "`eq'" `stat' ";pm|f1=1|data|-;pm|f1=2|data|-;pm|f1=3|data|-" "1.f1| 2.f1| 3.f1|"
    tmoder x1 "`wsum'"
    local v1 = trim(string(r(lo), "%24.17g"))
    local v2 = trim(string(r(m), "%24.17g"))
    local v3 = trim(string(r(hi), "%24.17g"))
    local it ";cov|income|data|x1=`v1';cov|income|data|x1=`v2';cov|income|data|x1=`v3'"
    tmi_block cme_income_x1 "`eq'" `stat' "`it'" "income|at1 income|at2 income|at3"
    tmi_block dif_income_x1 "`eq'" `stat' "`it'" "income|at2vs1 income|at3vs1" contrast
    tmoder income "`wsum'"
    local i1 = trim(string(r(lo), "%24.17g"))
    local i2 = trim(string(r(m), "%24.17g"))
    local i3 = trim(string(r(hi), "%24.17g"))
    local it ";cov|x1|data|income=`i1';cov|x1|data|income=`i2';cov|x1|data|income=`i3'"
    tmi_block cme_x1_income "`eq'" `stat' "`it'" "x1|at1 x1|at2 x1|at3"
    tmi_block dif_x1_income "`eq'" `stat' "`it'" "x1|at2vs1 x1|at3vs1" contrast
end

* trlr, cons(<numlist>): truncated regression's restricted fit for tlr's LR
* tests (unweighted, oim): the identified columns of the full fit (global
* T_MCOLS) without those the constraints set to 0, by truncreg (r(430)
* accepted: it only gives the start) polished by limml, whose e(ll) and
* e(converged) tlr reads. 82_stata_limreg_terms.do's, unchanged
capture program drop trlr
program define trlr, eclass
    syntax , cons(numlist)
    local drop ""
    foreach c of local cons {
        constraint get `c'
        local ex `"`r(contents)'"'
        local cn = trim(substr(`"`ex'"', 1, strpos(`"`ex'"', "=") - 1))
        if substr("`cn'", 1, 1) == "[" local cn = substr("`cn'", strpos("`cn'", "]") + 1, .)
        tcanon `cn'
        local drop "`drop' `r(name)'"
    }
    local all "$T_MCOLS"
    local cons_ "_cons"
    local keep : list all - drop
    local keep : list keep - cons_
    * each level marked bn: in an explicit list such as 2.f1 3.f1 Stata
    * would make the lowest listed level the base and drop its column
    local keepbn ""
    foreach k of local keep {
        local parts = subinstr("`k'", "#", " ", .)
        local out ""
        foreach pt of local parts {
            if ustrregexm("`pt'", "^([0-9]+)\.(.+)$") local pt = ustrregexs(1) + "bn." + ustrregexs(2)
            local out = cond("`out'" == "", "`pt'", "`out'#`pt'")
        }
        local keepbn "`keepbn' `out'"
    }
    local keep "`keepbn'"
    display as text "  trlr: dropping `drop'"
    capture noisily truncreg ytr `keep' if !missing(ytr), ll(0) $T_TOL
    if !inlist(_rc, 0, 430) exit _rc
    tempname BC
    matrix `BC' = e(b)
    local p = colsof(`BC')
    matrix `BC'[1, `p'] = ln(`BC'[1, `p'])
    limml ytr `keep' if !missing(ytr), lo(lo_tr) hi(hi_tr) ta(ta_tr) tb(tb_none) tolopts($T_TOL) from(`BC')
    display as result "  trlr: limml converged " e(converged) ", standardized gradient " %9.3e e(std_gradient)
end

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



capture program drop gentr
program define gentr
    quietly generate double lninc = ln(income)
    quietly generate double ihsw = asinh(wealth)
    quietly generate double lnhrs = ln(hours)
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

capture program drop fitpost
program define fitpost
    args keepeq ratio
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V' `keepeq'
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    * the log likelihood of the maximum-likelihood families only (T_LL)
    if "$T_LL" == "1" tp fit "" "" "" ll e(ll)
    if !missing(e(df_r)) tp fit "" "" "" df_r e(df_r)
    if "`ratio'" != "" {
        quietly `ratio'
        matrix `T' = r(table)
        tpcoef ratio `T' "" `keepeq'
    }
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

global T_SPEC tr
global T_LREQ ""
global T_VARY ""
global T_CONSOPT ""
global T_SKIPEQ ""

* ============================================================== Part A
* ---------------------------------------------------- linear (pipeline 75)
use "$T_DATADIR/sim_terms_ols.dta", clear
gentr
global T_FAM linear
global T_MODEL ols
foreach cs in classical hc1 hc3 cluster pw_hc1 pw_cluster {
    display as text _n "================ tr ols `cs'"
    global T_CASE `cs'
    casew `cs'
    local vce = cond("`cs'" == "classical", "vce(ols)", cond("`cs'" == "hc3", "vce(hc3)", cond(strpos("`cs'", "cluster"), "vce(cluster cluster_id)", "vce(robust)")))
    regress y `trterms' `wexp', `vce'
    fitpost
    ttr_margins "`wsum'" "`wvar'" ""
    ttr_tp ""
    ttr_tests wald ""
}

* ------------------------------------------- binary, fractional (76, 79)
global T_LL 1
foreach fam in binary fractional {
    use "$T_DATADIR/sim_terms_`fam'.dta", clear
    gentr
    global T_FAM `fam'
    local y = cond("`fam'" == "binary", "ybin", "yfrac")
    foreach model in logit probit {
        global T_MODEL `model'
        foreach cs in oim robust cluster pw_robust pw_cluster {
            display as text _n "================ tr `fam' `model' `cs'"
            global T_CASE `cs'
            casew `cs'
            if "`fam'" == "binary" {
                local fitcmd "`model' `y' `trterms' `wexp', `vce' `TOL' nolog"
                `fitcmd'
                local rat = cond("`model'" == "logit", "logit, or", "")
                fitpost "" "`rat'"
                local lr = cond("`cs'" == "oim", "lr", "wald")
            }
            else {
                local v2 = cond("`vce'" == "vce(oim)", "vce(robust)", "`vce'")
                local fitcmd "fracreg `model' `y' `trterms' `wexp', `v2' `TOL' nolog"
                `fitcmd'
                if "`cs'" == "oim" fr_repost_mb
                local rat = cond("`model'" == "logit", "fracreg, or", "")
                fitpost "" "`rat'"
                local lr "wald"
            }
            ttr_margins "`wsum'" "`wvar'" ""
            ttr_tp ""
            ttr_tests `lr' "`fitcmd'"
        }
    }
}

* ------------------------------------------------------- ordered (77)
use "$T_DATADIR/sim_terms_ordinal.dta", clear
gentr
global T_FAM ordinal
foreach model in ologit oprobit genlogit genprobit {
    global T_MODEL `model'
    local kind = cond(substr("`model'", 1, 3) == "gen", "gen", "po")
    local link = cond(strpos("`model'", "logit"), "logit", "probit")
    foreach cs in oim robust cluster pw_robust pw_cluster {
        display as text _n "================ tr ordinal `model' `cs'"
        global T_CASE `cs'
        casew `cs'
        if "`kind'" == "po" {
            global T_LREQ ""
            global T_VARY ""
            global T_CONSOPT ""
            local fitcmd "`model' yord `trterms' `wexp', `vce' `TOL' nolog"
            `fitcmd'
            local rat = cond("`link'" == "logit", "ologit, or", "")
            fitpost "" "`rat'"
        }
        else {
            global T_LREQ "eq1 eq2 eq3"
            global T_VARY "x1"
            global T_CONSOPT "xcons"
            local fitcmd "ordgen_fit yord `trterms' `wexp', model(npl) vary(x1) link(`link') `vce' tolopts(`TOL')"
            `fitcmd'
            local rat = cond("`link'" == "logit", "ordgen, or", "")
            fitpost keepeq "`rat'"
        }
        forvalues j = 1/4 {
            local pr "predict(outcome(#`j'))"
            if "`kind'" == "gen" local pr "predict(pr outcome(`j'))"
            ttr_margins "`wsum'" "`wvar'" "out`j'" "`pr'"
        }
        * the generalized models' margins in Mata (X1-F): margins' numerical
        * dydx() is about 1e-8 off; its blocks are kept as x_<block>
        if "`kind'" == "gen" {
            tmi_xcheck ame ame_income ame_wealth ame_hours mem pm_f1 cme_income_x1 dif_income_x1 cme_x1_income dif_x1_income
            global T_MIVARS "income wealth hours"
            global T_TVMAP "`tvmap'"
            tmi_setup gen `link' "`wvar'" ""
            forvalues j = 1/4 {
                tmi_tr "out`j'" `j' "`wsum'"
            }
            global T_MIVARS ""
            global T_TVMAP ""
        }
        local lr = cond("`cs'" == "oim", "lr", "wald")
        ttr_tests `lr' "`fitcmd'"
    }
}
global T_LREQ ""
global T_VARY ""
global T_CONSOPT ""

* --------------------------------------------------- multinomial (78)
use "$T_DATADIR/sim_terms_multinomial.dta", clear
gentr
global T_FAM multinomial
global T_LREQ "2 3"
global T_SKIPEQ "1"
foreach model in mlogit mprobit {
    global T_MODEL `model'
    local ip = cond("`model'" == "mprobit", "intpoints(100)", "")
    foreach cs in oim robust cluster pw_robust pw_cluster {
        display as text _n "================ tr multinomial `model' `cs'"
        global T_CASE `cs'
        casew `cs'
        local fitcmd "`model' ymn `trterms' `wexp', baseoutcome(1) `vce' `ip' `TOL' nolog"
        `fitcmd'
        local rat = cond("`model'" == "mlogit", "mlogit, rrr", "")
        fitpost keepeq "`rat'"
        forvalues j = 1/3 {
            ttr_margins "`wsum'" "`wvar'" "out`j'" "predict(outcome(#`j'))"
        }
        local lr = cond("`cs'" == "oim", "lr", "wald")
        ttr_tests `lr' "`fitcmd'"
    }
}
global T_LREQ ""
global T_SKIPEQ ""

* ----------------------------------------------------------- count (80)
use "$T_DATADIR/sim_terms_count.dta", clear
gentr
global T_FAM count
foreach model in poisson nb2 poisson_ni {
    global T_MODEL `model'
    local cmd = cond("`model'" == "nb2", "nbreg", "poisson")
    local y = cond("`model'" == "poisson_ni", "ynonint", "ycnt")
    local cases "oim robust cluster pw_robust pw_cluster"
    if "`model'" == "poisson_ni" local cases "oim robust"
    foreach cs of local cases {
        display as text _n "================ tr count `model' `cs'"
        global T_CASE `cs'
        casew `cs'
        local fitcmd "`cmd' `y' `trterms' `wexp', exposure(months) `vce' `TOL' nolog"
        `fitcmd'
        fitpost "" "`cmd', irr"
        ttr_margins "`wsum'" "`wvar'" ""
        ttr_tp ""
        local lr = cond("`cs'" == "oim", "lr", "wald")
        ttr_tests `lr' "`fitcmd'"
    }
}

* ------------------------------------------------------ zero inflation (81)
use "$T_DATADIR/sim_terms_zi.dta", clear
gentr
global T_FAM zi
global T_LREQ "yzi"
foreach model in zip zinb {
    global T_MODEL `model'
    foreach cs in oim robust cluster pw_robust pw_cluster {
        display as text _n "================ tr zi `model' `cs'"
        global T_CASE `cs'
        casew `cs'
        local fitcmd "`model' yzi `trterms' `wexp', inflate(x2 i.f1) exposure(months) `vce' `TOL' nolog"
        `fitcmd'
        fitpost keepeq "`model', irr"
        ttr_margins "`wsum'" "`wvar'" ""
        ttr_tp "yzi:"
        local lr = cond("`cs'" == "oim", "lr", "wald")
        ttr_tests `lr' "`fitcmd'"
    }
}
global T_LREQ ""

* --------------------------- Tobit, truncated, interval (82, 83): Mata
* the Mata engine's inputs from limml's e(b) (as 82's mata_setup), with the
* map of the transformed variables
capture program drop mata_setup_tr
program define mata_setup_tr
    args wvar tvmap
    local bn : colnames e(b)
    local bq : coleq e(b)
    local cols ""
    local idx ""
    local j = 0
    foreach b of local bn {
        local ++j
        local q : word `j' of `bq'
        if inlist("`q'", "lnsigma", "/") | "`b'" == "lnsigma" {
            local is `j'
            continue
        }
        tcanon `b'
        if "`r(kind)'" != "ok" continue
        local cols "`cols' `r(name)'"
        local idx "`idx' `j'"
    }
    local idx "`idx' `is'"
    mata: st_matrix("TMB", st_matrix("e(b)")[1, strtoreal(tokens("`idx'"))])
    mata: st_matrix("TMV", st_matrix("e(V)")[strtoreal(tokens("`idx'")), strtoreal(tokens("`idx'"))])
    tempvar touse
    quietly generate byte `touse' = e(sample)
    mata: tmata_load("`cols'", "x1 f1 income wealth hours", "`touse'", "`wvar'", "`tvmap'")
    global T_MCOLS "`cols'"
end

foreach fam in tobit interval {
    use "$T_DATADIR/sim_terms_`fam'.dta", clear
    gentr
    generate double ta_none = .
    generate double tb_none = .
    if "`fam'" == "tobit" {
        global T_FAM limreg
        generate double lo_two = cond(ycens <= 0, ., ycens)
        generate double hi_two = cond(ycens >= 4, ., ycens)
        generate double lo_low = cond(ycens <= 0, ., ycens)
        generate double hi_low = ycens
        generate double lo_up = ycens
        generate double hi_up = cond(ycens >= 4, ., ycens)
        generate double lo_tr = ytr
        generate double hi_tr = ytr
        generate double ta_tr = 0
        local models "tobit truncated"
    }
    else {
        global T_FAM interval
        generate double yy = cond(missing(ylo), yhi, ylo)
        local models "intreg"
    }
    foreach model of local models {
        global T_MODEL `model'
        local cases "oim robust cluster pw_robust pw_cluster"
        if "`model'" == "tobit" local cases "two_oim two_robust two_cluster two_pw_robust two_pw_cluster lower_oim upper_oim"
        if "`model'" == "truncated" local cases "lower_oim lower_robust lower_cluster lower_pw_robust lower_pw_cluster"
        local stats = cond("`model'" == "truncated", "xb pr e", "xb pr e ystar")
        foreach cs of local cases {
            display as text _n "================ tr `fam' `model' `cs'"
            global T_CASE `cs'
            casew `cs'
            if "`model'" == "tobit" {
                local lim = substr("`cs'", 1, strpos("`cs'", "_") - 1)
                local a = cond("`lim'" == "upper", ".", "0")
                local b = cond("`lim'" == "lower", ".", "4")
                local llo = cond("`lim'" == "upper", "", "ll(0)")
                local lup = cond("`lim'" == "lower", "", "ul(4)")
                local suf = cond("`lim'" == "two", "two", cond("`lim'" == "lower", "low", "up"))
                local cmdline "tobit ycens `trterms' `wexp', `llo' `lup' `vce' `TOL'"
                `cmdline'
                tempname BC
                matrix `BC' = e(b)
                local cll = e(ll)
                matrix `BC'[1, colsof(`BC')] = 0.5 * ln(`BC'[1, colsof(`BC')])
                limml ycens `trterms' `wexp', lo(lo_`suf') hi(hi_`suf') ta(ta_none) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
            }
            else if "`model'" == "truncated" {
                local a "0"
                local b "."
                local cmdline "truncreg ytr `trterms' `wexp', ll(0) `vce' `TOL'"
                capture noisily `cmdline'
                assert inlist(_rc, 0, 430)
                tempname BC
                matrix `BC' = e(b)
                local cll = e(ll)
                matrix `BC'[1, colsof(`BC')] = ln(`BC'[1, colsof(`BC')])
                limml ytr `trterms' `wexp' if !missing(ytr), lo(lo_tr) hi(hi_tr) ta(ta_tr) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
            }
            else {
                local a "0"
                local b "4"
                local cmdline "intreg ylo yhi `trterms' `wexp', `vce' `TOL'"
                capture noisily `cmdline'
                assert inlist(_rc, 0, 430)
                tempname BC
                matrix `BC' = e(b)
                local cll = e(ll)
                limml yy `trterms' `wexp', lo(ylo) hi(yhi) ta(ta_none) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
            }
            assert e(converged) == 1 & reldif(e(ll), `cll') < 1e-8
            fitpost keepeq
            mata_setup_tr "`wvar'" "`tvmap'"
            foreach st of local stats {
                tmata_tr `st' `st' `a' `b' "`wsum'"
            }
            ttr_tp ""
            local lr = cond(strpos("`cs'", "oim") & !strpos("`cs'", "pw_"), "lr", "wald")
            * truncated: the LR refit by trlr (truncreg with constraints()
            * ends in r(430) at these tolerances; 82's rule)
            local tcmd "`cmdline'"
            if "`model'" == "truncated" & "`lr'" == "lr" {
                global T_TOL "`TOL'"
                global T_CONSOPT "cons"
                * tlr appends cons(...) to the command's options
                local tcmd "trlr,"
            }
            ttr_tests `lr' "`tcmd'"
            global T_CONSOPT ""
        }
    }
}

* --------------------------------------------------------- panel (84)
global T_LL ""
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

use "$T_DATADIR/sim_terms_panel.dta", clear
xtset id t
gentr
global T_FAM panel
global T_PY y
foreach cs in pool_model pool_cluster pool_pw fe_model fe_cluster fe_pw fd_model fd_cluster fd_pw be_model re_model re_cluster {
    display as text _n "================ tr panel `cs'"
    local est = substr("`cs'", 1, strpos("`cs'", "_") - 1)
    local se = substr("`cs'", strpos("`cs'", "_") + 1, .)
    global T_MODEL `est'
    global T_CASE `cs'
    local wexp = cond("`se'" == "pw", "[pweight = w]", "")
    local wsum = cond("`se'" == "pw", "[aweight = w]", "")
    local wvar = cond("`se'" == "pw", "w", "")
    local vce = cond("`se'" == "model", "", "vce(cluster id)")
    if "`est'" == "pool" regress y `trterms' `wexp', `vce'
    if "`est'" == "fe" xtreg y `trterms' `wexp', fe `vce'
    if "`est'" == "fd" fdfit "`trterms'" "`wexp'" "`vce'"
    if "`est'" == "be" xtreg y `trterms', be
    if "`est'" == "re" xtreg y `trterms', re sa `vce'
    fitpost
    global T_NOPM = cond("`est'" == "fd", "1", "")
    * margins after xtreg, fe and be uses z; the spec's linear analyses use t
    * on the model's df (INTERACTIONS_SPEC.md, Section 3)
    if inlist("`est'", "fe", "be") global T_MDF "df(`=e(df_r)')"
    ttr_margins "`wsum'" "`wvar'" ""
    global T_MDF ""
    * first differences have no Predictive Margins (INTERACTIONS_SPEC.md,
    * Section 4); ttr_margins posts pm_f1 whatever T_NOPM says
    if "$T_NOPM" == "1" frame T: drop if block == "pm_f1" & family == "$T_FAM" & model == "$T_MODEL" & case == "$T_CASE" & spec == "$T_SPEC"
    ttr_tp ""
    ttr_tests wald ""
    global T_NOPM ""
    capture drop fds
}

* ============================================================== Part B
* pfit <est> <cs> <y> <terms>: one fit of the outcome models, linear (est
* ols) or panel
capture program drop pfit
program define pfit
    args est cs y terms
    local se = substr("`cs'", strpos("`cs'", "_") + 1, .)
    local wexp = cond(strpos("`cs'", "pw"), "[pweight = w]", "")
    if "`est'" == "ols" {
        local vce "vce(robust)"
        if "`cs'" == "classical" local vce "vce(ols)"
        if "`cs'" == "hc3" local vce "vce(hc3)"
        if strpos("`cs'", "cluster") local vce "vce(cluster cluster_id)"
        regress `y' `terms' `wexp', `vce'
        exit
    }
    local vce = cond("`se'" == "model", "", "vce(cluster id)")
    if "`est'" == "pool" regress `y' `terms' `wexp', `vce'
    if "`est'" == "fe" xtreg `y' `terms' `wexp', fe `vce'
    if "`est'" == "fd" {
        global T_PY `y'
        fdfit "`terms'" "`wexp'" "`vce'"
    }
    if "`est'" == "be" xtreg `y' `terms', be
    if "`est'" == "re" xtreg `y' `terms', re sa `vce'
end

* pelas <blk> <wsum> <ydiv>: the elasticities of the IHS outcome at the
* means (Section 3.11) by nlcom, mean(y) and mean(x) fixed (weighted means of
* the estimation sample; mean(y) of yihs / ydiv); posts block blk and leaves
* the estimates in matrix ELAS (for the units check)
capture program drop pelas
program define pelas
    args blk wsum ydiv
    tempvar yy p2 p3 touse
    quietly generate byte `touse' = e(sample)
    quietly generate double `yy' = yihs / `ydiv'
    quietly generate double `p2' = (f1 == 2)
    quietly generate double `p3' = (f1 == 3)
    foreach v in x1 x2 treat wealth {
        quietly summarize `v' if `touse' `wsum'
        local m_`v' = r(mean)
    }
    quietly summarize `yy' if `touse' `wsum'
    local ym = r(mean)
    quietly summarize `p2' if `touse' `wsum'
    local mp2 = r(mean)
    quietly summarize `p3' if `touse' `wsum'
    local mp3 = r(mean)
    local sy "(sqrt(`ym'^2 + 1) / `ym')"
    nlcom (x1: (_b[x1] + _b[c.x1#c.x2] * `m_x2') * `m_x1' * `sy') ///
          (x2: (_b[x2] + _b[c.x1#c.x2] * `m_x1' + _b[2.f1#c.x2] * `mp2' + _b[3.f1#c.x2] * `mp3') * `m_x2' * `sy') ///
          (treat: _b[treat] * `m_treat' * `sy') ///
          (income: _b[lninc] * `sy') ///
          (wealth: _b[ihsw] * `m_wealth' / sqrt(`m_wealth'^2 + 1) * `sy') ///
          (l2f1: 100 * (sinh(asinh(`ym') + _b[2.f1] + _b[2.f1#c.x2] * `m_x2') / `ym' - 1)) ///
          (l3f1: 100 * (sinh(asinh(`ym') + _b[3.f1] + _b[3.f1#c.x2] * `m_x2') / `ym' - 1))
    tempname B V
    matrix `B' = r(b)
    matrix `V' = r(V)
    local names "x1 x2 treat income wealth 2.f1 3.f1"
    forvalues i = 1/7 {
        local ni : word `i' of `names'
        tempname bb ss
        scalar `bb' = `B'[1,`i']
        scalar `ss' = sqrt(`V'[`i',`i'])
        tp `blk' "" "`ni'" "" b `bb'
        tp `blk' "" "`ni'" "" se `ss'
        forvalues j = 1/7 {
            local nj : word `j' of `names'
            tempname vv
            scalar `vv' = `V'[`i',`j']
            tp `blk' "" "`ni'|" "`nj'|" V `vv'
        }
    }
    matrix ELAS = `B'
end

local logyterms "x1 x2 treat i.f1 lninc ihsw c.x1#c.x2 i.f1#c.x2"
local ihsyterms "x1 x2 treat i.f1 lninc ihsw c.x1#c.x2 i.f1#c.x2"
foreach fam in linear panel {
    if "`fam'" == "linear" {
        use "$T_DATADIR/sim_terms_ols.dta", clear
        local cases "classical hc1 hc3 cluster pw_hc1 pw_cluster"
    }
    else {
        use "$T_DATADIR/sim_terms_panel.dta", clear
        xtset id t
        local cases "pool_model pool_cluster pool_pw fe_model fe_cluster fe_pw fd_model fd_cluster fd_pw be_model re_model re_cluster"
    }
    gentr
    generate double ly = ln(ypos)
    generate double iy = asinh(yihs)
    generate double iy100 = asinh(yihs / 100)
    global T_FAM `fam'
    foreach cs of local cases {
        local est = cond("`fam'" == "linear", "ols", substr("`cs'", 1, strpos("`cs'", "_") - 1))
        global T_MODEL `est'
        global T_CASE `cs'
        local wsum = cond(strpos("`cs'", "pw"), "[aweight = w]", "")
        * the log outcome: the percentage effects
        display as text _n "================ logy `fam' `cs'"
        global T_SPEC logy
        pfit `est' `cs' ly "`logyterms'"
        fitpost
        * margins after xtreg, fe and be uses z; the module t on the model's df
        local mdf = cond(inlist("`est'", "fe", "be"), "df(`=e(df_r)')", "")
        quietly margins, dydx(x1 x2 treat) `mdf'
        tempname T V
        matrix `T' = r(table)
        matrix `V' = r(V)
        * 100 times the estimate and SE (the statistic and p unchanged)
        forvalues j = 1/`=colsof(`T')' {
            matrix `T'[1, `j'] = 100 * `T'[1, `j']
            matrix `T'[2, `j'] = 100 * `T'[2, `j']
        }
        matrix `V' = 10000 * `V'
        tpmarg pct "" `T' `V'
        foreach l in 2 3 {
            quietly margins, expression(100 * (exp(_b[`l'.f1] + _b[`l'.f1#c.x2] * x2) - 1))
            tempname TT bb ss
            matrix `TT' = r(table)
            scalar `bb' = `TT'[1,1]
            scalar `ss' = `TT'[2,1]
            tp pct "" `l'.f1 "" b `bb'
            tp pct "" `l'.f1 "" se `ss'
        }
        tempname bb ss
        scalar `bb' = _b[lninc]
        scalar `ss' = _se[lninc]
        tp pct "" income "" b `bb'
        tp pct "" income "" se `ss'
        * the IHS covariate: 100 x the AME per unit of wealth, b times the
        * (weighted) mean of 1 / sqrt(wealth^2 + 1) (Section 3.10)
        tempvar tw
        tempname cw
        quietly generate double `tw' = 1 / sqrt(wealth^2 + 1) if e(sample)
        quietly summarize `tw' if e(sample) `wsum'
        scalar `cw' = r(mean)
        scalar `bb' = 100 * _b[ihsw] * `cw'
        scalar `ss' = 100 * _se[ihsw] * `cw'
        tp pct "" wealth "" b `bb'
        tp pct "" wealth "" se `ss'
        capture drop fds
        * the IHS outcome: the elasticities, and the units check
        display as text _n "================ ihsy `fam' `cs'"
        global T_SPEC ihsy
        pfit `est' `cs' iy "`ihsyterms'"
        fitpost
        pelas elas "`wsum'" 1
        tempname E1
        matrix `E1' = ELAS
        capture drop fds
        display as text _n "================ ihsy100 `fam' `cs'"
        global T_SPEC ihsy100
        pfit `est' `cs' iy100 "`ihsyterms'"
        fitpost
        pelas elas "`wsum'" 100
        tempname E2
        matrix `E2' = ELAS
        global T_SPEC ihsy
        local names "x1 x2 treat income wealth 2.f1 3.f1"
        forvalues i = 1/7 {
            local ni : word `i' of `names'
            tempname e1 e2 ch
            scalar `e1' = `E1'[1,`i']
            scalar `e2' = `E2'[1,`i']
            if abs(`e1') < 1e-8 scalar `ch' = `e2' - `e1'
            else scalar `ch' = 100 * (`e2' - `e1') / abs(`e1')
            tp units "" "`ni'" "" e1 `e1'
            tp units "" "`ni'" "" e100 `e2'
            tp units "" "`ni'" "" change `ch'
        }
        capture drop fds
    }
}

tsave "`refdir'/stata_terms_transform.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
