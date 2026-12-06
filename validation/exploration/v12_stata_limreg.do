* v12_stata_limreg.do
*
* Exploratory, for phase V1 of version 1.2.0: the Tobit family's tests in
* Stata, DIAGNOSTICS_SPEC.md Section 10, questions Q-T1 to Q-T4. Nothing it
* writes is a reference file. It writes only to the folder named by the
* environment variable V12_OUT (outside the repository). v12_r_limreg.R reads
* its results and judges each question against the specification.
* Run in batch mode from the repository root, as v12_stata_ols.do. The batch
* log is scanned and deleted as CONVENTIONS 7 says.
*
* Add-ons: tobcm (DIAGNOSTICS_SPEC.md Section 10.0), checked against its
* recorded SHA-256 by rm_check_ado (validation/stata_ado_lib.do).
*
* Reads   validation/data/sim_tobit.dta, sim_terms_tobit.dta, sim_truncated.dta
* Writes  <V12_OUT>/v12_stata_limreg_run.log  this script's own log
*         <V12_OUT>/v12_stata_limreg.dta      long form: section, case,
*                                             quantity, value, strvalue
*
* Sections
*   het  Q-T1: intreg with het() on the 401(k) data as Tobit intervals
*        (censored at 0 and 15) and as survey bands, and on the terms data
*        with a product and a log; model-based (LR by lrtest), robust,
*        clustered and [pw] (Wald on the lnsigma equation); every estimate,
*        the log likelihoods, and the statistics
*   cm   Q-T2, Q-T4: the CM statistic of Section 4.2 computed here from the
*        fit's scores (predict, scores) and the moment contributions, for
*        Tobit at 0 and 15, Tobit at 0 only, and interval regression on the
*        bands; tobcm after tobit, ll(0) (with generated indicators and with
*        i.f1), its refusals (ll(0) ul(15), ll(1)), after [pw] and
*        vce(robust), and its bootstrap (pbs reps(25), bsfile) under Stata 19
*   tr   Q-T3: whether truncreg accepts het()
* Random numbers: tobcm's bootstrap (seed 20261121), only to see that it
* runs; its draws are not compared.

version 19
clear all
set more off
set linesize 255

local out : env V12_OUT
if "`out'" == "" {
    display as error "V12_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture log close _all
log using "`out'/v12_stata_limreg_run.log", replace text name(v12)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

include validation/stata_ado_lib.do
local sha_tobcm "124f3ba2d4d15b4c15f596c9dca99678e0341f828807dfafdd0e9c4f8d619641"
local sha_tobsimdta "2169594e69587c8bfffaea47d0dd409395057d624e32b4d0e560d16ba6569467"
rm_check_ado tobcm `sha_tobcm' `adodir'
rm_check_ado _tobsimdta `sha_tobsimdta' `adodir'
which tobcm

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

capture frame drop R
frame create R str8 section str32 case str40 quantity double value str244 strvalue
capture program drop xp
program define xp
    args section case quantity value strvalue
    frame post R ("`section'") ("`case'") ("`quantity'") (`value') (`"`strvalue'"')
end
capture program drop xpb
program define xpb
    args section case
    tempname b
    matrix `b' = e(b)
    local names : colfullnames `b'
    local k = colsof(`b')
    forvalues j = 1/`k' {
        local nm : word `j' of `names'
        xp `section' `case' b_`j' `=`b'[1,`j']' "`nm'"
    }
    xp `section' `case' ll `=e(ll)' ""
    xp `section' `case' N `=e(N)' ""
end

* The CM statistic of Section 4.2 from the current intreg or tobit fit:
* lo, hi the observation bounds (missing = open), xvars the covariates
capture program drop cmstat
program define cmstat, rclass
    args lo hi sigma xvars
    tempvar xb mu zl zu P m3 m4 one
    predict double `xb', xb
    gen double `zl' = (`lo' - `xb') / `sigma'
    gen double `zu' = (`hi' - `xb') / `sigma'
    gen double `P' = cond(missing(`lo'), normal(`zu'), cond(missing(`hi'), normal(-`zl'), normal(`zu') - normal(`zl')))
    gen double `m3' = .
    gen double `m4' = .
    * a point
    replace `m3' = ((`hi' - `xb') / `sigma')^3 if `lo' == `hi' & !missing(`lo')
    replace `m4' = ((`hi' - `xb') / `sigma')^4 - 3 if `lo' == `hi' & !missing(`lo')
    * an interval, the terms of an open end 0
    tempvar tl3 tu3 tl4 tu4
    gen double `tl3' = cond(missing(`lo'), 0, (`zl'^2 + 2) * normalden(`zl'))
    gen double `tu3' = cond(missing(`hi'), 0, (`zu'^2 + 2) * normalden(`zu'))
    gen double `tl4' = cond(missing(`lo'), 0, (`zl'^3 + 3 * `zl') * normalden(`zl'))
    gen double `tu4' = cond(missing(`hi'), 0, (`zu'^3 + 3 * `zu') * normalden(`zu'))
    replace `m3' = (`tl3' - `tu3') / `P' if !(`lo' == `hi' & !missing(`lo'))
    replace `m4' = (`tl4' - `tu4') / `P' if !(`lo' == `hi' & !missing(`lo'))
    * the scores of the two equations, times the covariates
    tempvar s1 s2
    predict double `s1' `s2', scores
    local g ""
    local j = 0
    foreach v of local xvars {
        local ++j
        tempvar g`j'
        gen double `g`j'' = `s1' * `v'
        local g "`g' `g`j''"
    }
    gen double `one' = 1
    tempname hold
    _estimates hold `hold', restore
    quietly regress `one' `m3' `m4' `s1' `s2' `g', noconstant
    return scalar cm = e(N) - e(rss)
    return scalar N = e(N)
end

* ---------------------------------------------------------------- Q-T1, Q-T2, Q-T4
use "validation/data/sim_tobit.dta", clear
gen double lo = cond(contrib_pct <= 0, ., contrib_pct)
gen double hi = cond(contrib_pct >= 15, ., contrib_pct)
tab f1, gen(fd)
* homoskedastic, as Tobit intervals: the 401(k) Tobit
intreg lo hi x1 x2 i.f1, `TOL'
xpb het tobit_hom
estimates store hom
local sig = exp(_b[lnsigma:_cons])
cmstat lo hi `sig' "x1 x2 fd2 fd3"
xp cm tobit_two cm `=r(cm)' ""
xp cm tobit_two cm_N `=r(N)' ""
* heteroskedastic, model-based: LR
intreg lo hi x1 x2 i.f1, het(x1 x2 i.f1) `TOL'
xpb het tobit_het
estimates store het
lrtest hom het
xp het tobit_het lr `=r(chi2)' ""
xp het tobit_het lr_df `=r(df)' ""
xp het tobit_het lr_p `=r(p)' ""
test [lnsigma]x1 [lnsigma]x2 [lnsigma]2.f1 [lnsigma]3.f1
xp het tobit_het wald_oim `=r(chi2)' ""
* robust, clustered, weighted: Wald
foreach c in robust cluster pw {
    local opt = cond("`c'" == "robust", "vce(robust)", cond("`c'" == "cluster", "vce(cluster cluster_id)", "vce(robust)"))
    local wt = cond("`c'" == "pw", "[pw = w]", "")
    intreg lo hi x1 x2 i.f1 `wt', het(x1 x2 i.f1) `opt' `TOL'
    xpb het tobit_het_`c'
    test [lnsigma]x1 [lnsigma]x2 [lnsigma]2.f1 [lnsigma]3.f1
    xp het tobit_het_`c' wald `=r(chi2)' ""
    xp het tobit_het_`c' wald_df `=r(df)' ""
    capture noisily lrtest hom .
    local rc = _rc
    xp het tobit_het_`c' lrtest_rc `rc' ""
}
* the survey bands (interval regression)
intreg contrib_lo contrib_hi x1 x2 i.f1, `TOL'
xpb het band_hom
estimates store bhom
local sig = exp(_b[lnsigma:_cons])
cmstat contrib_lo contrib_hi `sig' "x1 x2 fd2 fd3"
xp cm band cm `=r(cm)' ""
intreg contrib_lo contrib_hi x1 x2 i.f1, het(x1 x2 i.f1) `TOL'
xpb het band_het
estimates store bhet
lrtest bhom bhet
xp het band_het lr `=r(chi2)' ""
xp het band_het lr_df `=r(df)' ""
* Tobit at 0 only (rows at 15 taken as seen), for tobcm
tobit contrib_pct x1 x2 fd2 fd3, ll(0) `TOL'
xpb cm tobit_ll0
local sig = _b[/var(e.contrib_pct)]^0.5
gen double lo0 = cond(contrib_pct <= 0, ., contrib_pct)
gen double hi0 = contrib_pct
replace hi0 = 0 if contrib_pct <= 0
cmstat lo0 hi0 `sig' "x1 x2 fd2 fd3"
xp cm tobit_ll0 cm `=r(cm)' ""
capture noisily tobcm
local rc = _rc
xp cm tobcm_dummies rc `rc' ""
if `rc' == 0 {
    xp cm tobcm_dummies cm `=r(cm)' ""
    xp cm tobcm_dummies p `=r(p)' ""
}
set seed 20261121
capture erase "`out'/v12_tobcm_bs.dta"
timer clear 1
timer on 1
capture noisily tobcm, pbs reps(25) bsfile("`out'/v12_tobcm_bs")
local rc = _rc
timer off 1
xp cm tobcm_pbs rc `rc' ""
if `rc' == 0 {
    xp cm tobcm_pbs cm `=r(cm)' ""
    xp cm tobcm_pbs cval5 `=r(cval5)' ""
    xp cm tobcm_pbs asympval `=r(asympval)' ""
    quietly timer list 1
    xp cm tobcm_pbs secs `=r(t1)' ""
    preserve
    use "`out'/v12_tobcm_bs.dta", clear
    xp cm tobcm_pbs reps_kept `=_N' ""
    restore
}
* tobcm after tobit fitted under version 12 (the e() layout tobcm reads)
version 12: tobit contrib_pct x1 x2 fd2 fd3, ll(0) `TOL'
xp cm tobit_ll0_v12 llopt_is_string `=("`: type e(llopt)'" != "")' "`e(llopt)'"
capture noisily tobcm
local rc = _rc
xp cm tobcm_v12 rc `rc' ""
if `rc' == 0 {
    xp cm tobcm_v12 cm `=r(cm)' ""
    xp cm tobcm_v12 p `=r(p)' ""
}
set seed 20261121
capture erase "`out'/v12_tobcm_bs12.dta"
timer clear 2
timer on 2
capture noisily tobcm, pbs reps(25) bsfile("`out'/v12_tobcm_bs12")
local rc = _rc
timer off 2
xp cm tobcm_v12_pbs rc `rc' ""
if `rc' == 0 {
    xp cm tobcm_v12_pbs cm `=r(cm)' ""
    xp cm tobcm_v12_pbs cval5 `=r(cval5)' ""
    xp cm tobcm_v12_pbs asympval `=r(asympval)' ""
    quietly timer list 2
    xp cm tobcm_v12_pbs secs `=r(t2)' ""
    preserve
    use "`out'/v12_tobcm_bs12.dta", clear
    xp cm tobcm_v12_pbs reps_kept `=_N' ""
    restore
}
* tobcm with a factor variable
tobit contrib_pct x1 x2 i.f1, ll(0) `TOL'
capture noisily tobcm
local rc = _rc
xp cm tobcm_fv rc `rc' ""
if `rc' == 0 xp cm tobcm_fv cm `=r(cm)' ""
* tobcm's refusals and its behavior under weights and robust SEs
tobit contrib_pct x1 x2 fd2 fd3, ll(0) ul(15) `TOL'
capture noisily tobcm
local rc = _rc
xp cm tobcm_ll0ul15 rc `rc' ""
tobit contrib_pct x1 x2 fd2 fd3, ll(1) `TOL'
capture noisily tobcm
local rc = _rc
xp cm tobcm_ll1 rc `rc' ""
tobit contrib_pct x1 x2 fd2 fd3 [pw = w], ll(0) `TOL'
capture noisily tobcm
local rc = _rc
xp cm tobcm_pw rc `rc' ""
if `rc' == 0 xp cm tobcm_pw cm `=r(cm)' ""
tobit contrib_pct x1 x2 fd2 fd3, ll(0) vce(robust) `TOL'
capture noisily tobcm
local rc = _rc
xp cm tobcm_robust rc `rc' ""
if `rc' == 0 xp cm tobcm_robust cm `=r(cm)' ""

* the terms data: a product and a log in both equations
use "validation/data/sim_terms_tobit.dta", clear
gen double lninc = ln(income)
gen double lo = cond(ycens <= 0, ., ycens)
gen double hi = cond(ycens >= 15, ., ycens)
summarize ycens
xp het terms_data ymin `=r(min)' ""
xp het terms_data ymax `=r(max)' ""
intreg lo hi x1 x2 c.x1#c.x2 lninc i.f1, `TOL'
xpb het terms_hom
estimates store thom
intreg lo hi x1 x2 c.x1#c.x2 lninc i.f1, het(x1 x2 c.x1#c.x2 lninc i.f1) `TOL'
xpb het terms_het
estimates store thet
lrtest thom thet
xp het terms_het lr `=r(chi2)' ""
xp het terms_het lr_df `=r(df)' ""

* ---------------------------------------------------------------- Q-T3
use "validation/data/sim_truncated.dta", clear
capture noisily truncreg assets_k x1 x2 i.f1, ll(250) het(x1 x2)
local rc = _rc
xp tr truncreg_het rc `rc' ""

frame R: save "`out'/v12_stata_limreg.dta", replace
log close v12
