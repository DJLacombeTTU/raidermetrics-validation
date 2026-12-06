* v12_stata_binreg.do
*
* Exploratory, for phase V1 of version 1.2.0: Binary Regression's new tests
* in Stata, DIAGNOSTICS_SPEC.md Section 10, questions Q-B1 to Q-B3. Nothing it
* writes is a reference file. It writes only to the folder named by the
* environment variable V12_OUT (outside the repository). v12_r_binreg.R reads
* its results and judges each question against the specification.
* Run in batch mode from the repository root, as v12_stata_ols.do. The batch
* log is scanned and deleted as CONVENTIONS 7 says.
*
* Reads   validation/data/sim_binary.dta
* Writes  <V12_OUT>/v12_stata_binreg_run.log  this script's own log
*         <V12_OUT>/v12_stata_binreg.dta      long form: section, case,
*                                             quantity, value, strvalue
*         <V12_OUT>/v12_binreg_p.csv          each fit's fitted probabilities
*                                             and the outcome, for R
*
* Sections
*   hl   Q-B1: estat gof, group(10) table and group(5) after logit and probit
*        with x1 x2 i.f1; after a model with three distinct predictions
*        (i.f1 only: ties and collapsed groups); after vce(robust),
*        vce(cluster) and [pw = w]
*   roc  Q-B2: roctab ybin phat, detail (DeLong's SE, the interval) and lroc,
*        nograph after logit and probit; under [pw = w] and vce(robust)
*   cls  Q-B3: estat classification, unchanged since 1.0.0 (a smoke check)
* No random numbers are drawn here.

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
log using "`out'/v12_stata_binreg_run.log", replace text name(v12)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
capture frame drop R
frame create R str8 section str32 case str40 quantity double value str244 strvalue
capture program drop xp
program define xp
    args section case quantity value strvalue
    frame post R ("`section'") ("`case'") ("`quantity'") (`value') (`"`strvalue'"')
end
capture program drop hlrec
program define hlrec
    args case g
    capture noisily estat gof, group(`g') table
    local rc = _rc
    xp hl `case' g`g'_rc `rc' ""
    if `rc' == 0 {
        xp hl `case' g`g'_chi2 `=r(chi2)' ""
        xp hl `case' g`g'_df `=r(df)' ""
        xp hl `case' g`g'_m `=r(m)' ""
        xp hl `case' g`g'_p `=r(p)' ""
    }
end
capture program drop rocrec
program define rocrec
    args case p wexp
    capture noisily roctab ybin `p' `wexp', detail
    local rc = _rc
    xp roc `case' roctab_rc `rc' ""
    if `rc' == 0 {
        xp roc `case' area `=r(area)' ""
        xp roc `case' se `=r(se)' ""
        xp roc `case' lb `=r(lb)' ""
        xp roc `case' ub `=r(ub)' ""
        xp roc `case' N `=r(N)' ""
    }
    capture noisily lroc, nograph
    local rc = _rc
    xp roc `case' lroc_rc `rc' ""
    if `rc' == 0 xp roc `case' lroc_area `=r(area)' ""
end

use "validation/data/sim_binary.dta", clear
logit ybin x1 x2 i.f1, `TOL'
predict double p_logit, pr
* estat classification first: after two estat gof ..., table calls, lroc and
* estat classification found no observations in an earlier run (an
* interaction inside this do-file, not a question of Section 10)
capture noisily estat classification
local rc = _rc
xp cls logit rc `rc' ""
if `rc' == 0 {
    xp cls logit correct `=r(P_corr)' ""
    xp cls logit sens `=r(P_p1)' ""
    xp cls logit spec `=r(P_n0)' ""
}
hlrec logit 10
hlrec logit 5
rocrec logit p_logit ""
probit ybin x1 x2 i.f1, `TOL'
predict double p_probit, pr
hlrec probit 10
rocrec probit p_probit ""
* three distinct predictions: ties and collapsed groups
logit ybin i.f1, `TOL'
predict double p_f1, pr
hlrec f1only 10
hlrec f1only 3
* SE types and weights
logit ybin x1 x2 i.f1, vce(robust) `TOL'
hlrec robust 10
rocrec robust p_logit ""
logit ybin x1 x2 i.f1, vce(cluster cluster_id) `TOL'
hlrec cluster 10
logit ybin x1 x2 i.f1 [pw = w], `TOL'
predict double p_pw, pr
hlrec pw 10
rocrec pw p_pw "[pw = w]"
capture noisily roctab ybin p_pw [fw = cluster_id]
xp roc pw roctab_fw_rc `=_rc' ""
gen long row = _n
format p_logit p_probit p_f1 p_pw %21.17g
export delimited row ybin p_logit p_probit p_f1 p_pw w using "`out'/v12_binreg_p.csv", replace

frame R: save "`out'/v12_stata_binreg.dta", replace
log close v12
