* 88_stata_limreg_diag.do
*
* The Stata references for the Tobit family's heteroskedasticity test and
* conditional-moment statistic (DIAGNOSTICS_SPEC.md, Sections 4.1 and 4.2;
* pipeline 88). It runs once: its file is a reference file, written without
* replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\88_stata_limreg_diag.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: tobcm (DIAGNOSTICS_SPEC.md Section 10.0), checked by rm_check_ado
* (validation/stata_ado_lib.do), for a reported cross-check only (V1-C).
* Shared programs: validation/terms_stata_lib.do (the long form).
*
* Reads   validation/data/sim_tobit.dta, sim_terms_tobit.dta (committed);
*         <datadir>/sim_diag_tobit.dta (script 87a), <datadir> the folder
*         named by RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/data
* Writes  <refdir>/stata_diag_limreg.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 88_stata_limreg_diag.log, to validation/output, or to the
*         same folder when RAIDERMETRICS_REF_DIR is set
*
* Every model is fitted by intreg on the rows' observation intervals (a
* Tobit row at or below the lower limit is (., a], at or above the upper
* [b, .)), at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) (rule 5
* from 1.1.0), the design columns as named double variables (x1 x2 f1_2
* f1_3; the terms spec also x1x2 and lninc). Each spec's block reloads its
* data (Section 11.2).
* Specs (family limreg; model tobit or interval):
*   tobit   contrib_pct, censored at 0 and 15 (sim_tobit)
*   band    the survey bands contrib_lo, contrib_hi (sim_tobit; interval)
*   terms   ycens, censored at 0 and 4, on x1 x2 x1x2 lninc f1_2 f1_3
*           (sim_terms_tobit: a product and a log)
*   dhet    yhet, censored at 0 and 10 (sim_diag_tobit: sigma varying with x1)
*   dskew   yskew, censored at 0 and 10 (skewed errors)
*   dnorm   ynorm, censored at 0 and 10 (normal errors)
*   ll0     contrib_pct censored at 0 only (rows at 15 taken as seen): the CM
*           statistic, and tobcm's after version 12: tobit, ll(0), reported
* Blocks:
*   het     case oim: ll_hom, ll_het, lr = 2 (ll_het - ll_hom), df, p, from
*           intreg and intreg, het(the same columns); cases robust,
*           cluster, pw ([pw = w], vce(robust)): the Wald chi2 of the lnsigma
*           columns (test [lnsigma]...), df, p
*   cm      case oim: the CM statistic of Section 4.2, n R^2 (uncentered) of
*           1 on the scores in (b, ln sigma) and the moment contributions,
*           all computed here from the homoskedastic fit's xb and sigma
*           (analytic scores, as tobcm computes them); quantity cm, N
*   x_tobcm tobcm's statistic (spec ll0), reported, not judged
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
global D_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_diag_limreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_diag_limreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/88_stata_limreg_diag.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
include validation/stata_ado_lib.do
local sha_tobcm "124f3ba2d4d15b4c15f596c9dca99678e0341f828807dfafdd0e9c4f8d619641"
local sha_tobsimdta "2169594e69587c8bfffaea47d0dd409395057d624e32b4d0e560d16ba6569467"
rm_check_ado tobcm `sha_tobcm' `adodir'
rm_check_ado _tobsimdta `sha_tobsimdta' `adodir'
which tobcm
include validation/terms_stata_lib.do
global T_FAM limreg
global TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

* the bounds lo, hi of a censored outcome y with limits a, b
capture program drop dbounds
program define dbounds
    args y a b
    gen double lo = cond(`y' <= `a', ., `y')
    gen double hi = cond(`y' >= `b', ., `y')
end
capture program drop dcols
program define dcols
    gen double f1_2 = (f1 == 2)
    gen double f1_3 = (f1 == 3)
end

* het: the LR (oim) of the current data's lo hi on cols
capture program drop dhet_lr
program define dhet_lr
    args cols
    quietly intreg lo hi `cols', $TOL
    if !e(converged) error 430
    local llh = e(ll)
    quietly intreg lo hi `cols', het(`cols') $TOL
    if !e(converged) error 430
    local llt = e(ll)
    local q : word count `cols'
    tp het "" "" "" ll_hom `llh'
    tp het "" "" "" ll_het `llt'
    tp het "" "" "" lr `=2 * (`llt' - `llh')'
    tp het "" "" "" df `q'
    tp het "" "" "" p `=chi2tail(`q', 2 * (`llt' - `llh'))'
end
* het: the Wald test of the lnsigma columns under vce (and weights)
capture program drop dhet_wald
program define dhet_wald
    args cols vce wt
    quietly intreg lo hi `cols' `wt', het(`cols') vce(`vce') $TOL
    if !e(converged) error 430
    local tl ""
    foreach c of local cols {
        local tl "`tl' [lnsigma]`c'"
    }
    quietly test `tl'
    tp het "" "" "" chi2 r(chi2)
    tp het "" "" "" df r(df)
    tp het "" "" "" p r(p)
end
* cm: the CM statistic from the homoskedastic fit of lo hi on cols
capture program drop dcm
program define dcm
    args cols
    quietly intreg lo hi `cols', $TOL
    if !e(converged) error 430
    tempvar xb zl zu fl fu P dm ds m3 m4 one pt
    quietly predict double `xb', xb
    local s = exp(_b[lnsigma:_cons])
    quietly {
        gen byte `pt' = !missing(lo) & !missing(hi) & lo == hi
        gen double `zl' = cond(missing(lo), 0, (lo - `xb') / `s')
        gen double `zu' = cond(missing(hi), 0, (hi - `xb') / `s')
        gen double `fl' = cond(missing(lo), 0, normalden(`zl'))
        gen double `fu' = cond(missing(hi), 0, normalden(`zu'))
        gen double `P' = cond(missing(lo), normal(`zu'), cond(missing(hi), normal(-`zl'), normal(`zu') - normal(`zl')))
        gen double `dm' = cond(`pt', `zu' / `s', (`fl' - `fu') / (`s' * `P'))
        gen double `ds' = cond(`pt', `zu'^2 - 1, (`zl' * `fl' - `zu' * `fu') / `P')
        gen double `m3' = cond(`pt', `zu'^3, ((`zl'^2 + 2) * `fl' - (`zu'^2 + 2) * `fu') / `P')
        gen double `m4' = cond(`pt', `zu'^4 - 3, ((`zl'^3 + 3 * `zl') * `fl' - (`zu'^3 + 3 * `zu') * `fu') / `P')
        gen double `one' = 1
    }
    local g ""
    local j 0
    foreach c of local cols {
        local ++j
        tempvar g`j'
        quietly gen double `g`j'' = `c' * `dm'
        local g "`g' `g`j''"
    }
    tempname hold
    _estimates hold `hold', restore
    quietly regress `one' `dm' `g' `ds' `m3' `m4', noconstant
    tp cm "" "" "" cm `=e(N) - e(rss)'
    tp cm "" "" "" N e(N)
end

* one spec: use the data, build lo, hi and the columns, then every block
capture program drop dspec
program define dspec
    args spec model file y a b cols terms
    global T_SPEC `spec'
    global T_MODEL `model'
    foreach c in oim robust cluster pw {
        global T_CASE `c'
        use "`file'", clear
        dcols
        if "`terms'" == "terms" {
            gen double x1x2 = x1 * x2
            gen double lninc = ln(income)
        }
        if "`model'" == "interval" {
            gen double lo = contrib_lo
            gen double hi = contrib_hi
        }
        else dbounds `y' `a' `b'
        if "`c'" == "oim" {
            dhet_lr "`cols'"
            dcm "`cols'"
        }
        else if "`c'" == "robust" dhet_wald "`cols'" robust ""
        else if "`c'" == "cluster" dhet_wald "`cols'" "cluster cluster_id" ""
        else dhet_wald "`cols'" robust "[pw = w]"
    }
end

local c4 "x1 x2 f1_2 f1_3"
dspec tobit tobit "validation/data/sim_tobit.dta" contrib_pct 0 15 "`c4'" ""
dspec band interval "validation/data/sim_tobit.dta" "" . . "`c4'" ""
dspec terms tobit "validation/data/sim_terms_tobit.dta" ycens 0 4 "x1 x2 x1x2 lninc f1_2 f1_3" terms
dspec dhet tobit "$D_DATADIR/sim_diag_tobit.dta" yhet 0 10 "`c4'" ""
dspec dskew tobit "$D_DATADIR/sim_diag_tobit.dta" yskew 0 10 "`c4'" ""
dspec dnorm tobit "$D_DATADIR/sim_diag_tobit.dta" ynorm 0 10 "`c4'" ""

* ll0: Tobit at 0 only, and tobcm's statistic after version 12: tobit
global T_SPEC ll0
global T_MODEL tobit
global T_CASE oim
use "validation/data/sim_tobit.dta", clear
dcols
gen double lo = cond(contrib_pct <= 0, ., contrib_pct)
gen double hi = cond(contrib_pct <= 0, 0, contrib_pct)
dcm "`c4'"
use "validation/data/sim_tobit.dta", clear
dcols
quietly version 12: tobit contrib_pct `c4', ll(0) $TOL
quietly tobcm
tp x_tobcm "" "" "" cm r(cm)

tsave "`refdir'/stata_diag_limreg.dta"
log close ref
