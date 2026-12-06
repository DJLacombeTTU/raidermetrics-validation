* v12_stata_margins.do
*
* Exploratory, for phase V1 of version 1.2.0: elasticities, plot grids, count
* frequencies, the link test and Poisson's goodness of fit in Stata,
* DIAGNOSTICS_SPEC.md Section 10, questions Q-E1 to Q-E3, Q-K1 to Q-K3 and
* Q-P1. Nothing it writes is a reference file. It writes only to the folder
* named by the environment variable V12_OUT (outside the repository).
* v12_r_margins.R reads its results and judges each question against the
* specification.
* Run in batch mode from the repository root, as v12_stata_ols.do. The batch
* log is scanned and deleted as CONVENTIONS 7 says.
*
* Reads   validation/data/sim_ols_pw.dta, sim_terms_binary.dta, sim_tobit.dta,
*         sim_ordinal.dta, sim_count.dta, sim_terms_count.dta, sim_binary.dta,
*         sim_fractional.dta, sim_truncated.dta
* Writes  <V12_OUT>/v12_stata_margins_run.log  this script's own log
*         <V12_OUT>/v12_stata_margins.dta      long form: section, case,
*                                              quantity, value, strvalue
*
* Sections
*   dom  Q-E1: eyex/eydx/dyex after regress with predictions at or below 0,
*        with a covariate that takes values at or below 0, with a factor in
*        eyex(), with atmeans; after tobit with predict(xb) (latent mean)
*   grd  Q-E2: margins, at(x1 = (-2(1)2)) after logit with c.x1#c.x2 (average
*        and atmeans), at() of a factor for lines, dydx(x1) at(x2 = grid);
*        after ologit with predict(outcome(#)); after tobit with ystar(0,15)
*   frq  Q-E3: predict, pr(k) averaged, and pr(K, .), after poisson and nbreg
*   lnk  Q-K1 to Q-K3: linktest after logit, probit, fracreg, poisson, nbreg,
*        tobit, truncreg, intreg, ologit, oprobit; with vce(robust),
*        vce(cluster) and [pw]; the refit by hand, to tell which options the
*        refit carries; poisson with exposure()
*   gof  Q-P1: estat gof after poisson on a non-integer outcome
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
log using "`out'/v12_stata_margins_run.log", replace text name(v12)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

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
    forvalues j = 1/`=colsof(`b')' {
        local nm : word `j' of `names'
        xp `section' `case' b_`j' `=`b'[1,`j']' "`nm'"
    }
end
* run a margins command; record rc and the first n estimates and SEs
capture program drop mrec
program define mrec
    args section case n cmd
    capture noisily `cmd'
    local rc = _rc
    xp `section' `case' rc `rc' ""
    if `rc' == 0 {
        tempname t
        matrix `t' = r(table)
        local m = min(`n', colsof(`t'))
        forvalues j = 1/`m' {
            xp `section' `case' est_`j' `=`t'[1,`j']' ""
            xp `section' `case' se_`j' `=`t'[2,`j']' ""
        }
    }
end
* linktest, recording rc and t
capture program drop lrec
program define lrec
    args case opts
    capture noisily linktest, `opts'
    local rc = _rc
    xp lnk `case' rc `rc' ""
    if `rc' == 0 xp lnk `case' t `=r(t)' ""
end
* the refit by hand: cmd y _hat _hatsq [wt], opts; t of _hatsq
capture program drop lhand
program define lhand
    args case cmd y wt opts
    tempname hold
    _estimates hold `hold', restore
    capture noisily `cmd' `y' lhat lhat2 `wt', `opts'
    local rc = _rc
    xp lnk `case' rc `rc' ""
    if `rc' == 0 xp lnk `case' t `=_b[lhat2]/_se[lhat2]' ""
end

* ---------------------------------------------------------------- Q-E1
use "validation/data/sim_ols_pw.dta", clear
regress y x1 x2 i.f1
predict double yh, xb
count if yh <= 0
xp dom ols npos_le0 `=r(N)' ""
summarize x1
xp dom ols x1_min `=r(min)' ""
xpb dom ols
mrec dom ols_eyex_x1 1 "margins, eyex(x1)"
mrec dom ols_eydx_x1 1 "margins, eydx(x1)"
mrec dom ols_dyex_x1 1 "margins, dyex(x1)"
mrec dom ols_eyex_x1_atmeans 1 "margins, eyex(x1) atmeans"
mrec dom ols_eyex_f1 2 "margins, eyex(f1)"
summarize y
gen double yc = y - r(mean) - 2
regress yc x1 x2 i.f1
predict double ych, xb
count if ych <= 0
xp dom olsneg npos_le0 `=r(N)' ""
xpb dom olsneg
mrec dom olsneg_eyex_x1 1 "margins, eyex(x1)"
mrec dom olsneg_eydx_x1 1 "margins, eydx(x1)"
mrec dom olsneg_dyex_x1 1 "margins, dyex(x1)"
mrec dom olsneg_eyex_x1_atmeans 1 "margins, eyex(x1) atmeans"
use "validation/data/sim_tobit.dta", clear
tobit contrib_pct x1 x2 i.f1, ll(0) ul(15) `TOL'
predict double xbt, xb
count if xbt <= 0
xp dom tobit npos_le0 `=r(N)' ""
mrec dom tobit_eyex_xb 1 "margins, eyex(x1) predict(xb)"
mrec dom tobit_eyex_ystar 1 "margins, eyex(x1) predict(ystar(0,15))"

* ---------------------------------------------------------------- Q-E2
use "validation/data/sim_terms_binary.dta", clear
logit ybin x1 x2 c.x1#c.x2 i.f1, `TOL'
xpb grd logit
mrec grd logit_grid 5 "margins, at(x1 = (-2(1)2))"
mrec grd logit_grid_atmeans 5 "margins, at(x1 = (-2(1)2)) atmeans"
mrec grd logit_grid_f1 15 "margins, at(x1 = (-2(1)2) f1 = (1 2 3))"
mrec grd logit_dydx_grid 5 "margins, dydx(x1) at(x2 = (-2(1)2))"
mrec grd logit_eyex 1 "margins, eyex(x1)"
use "validation/data/sim_ordinal.dta", clear
ologit y_ord x1 x2 i.f1, `TOL'
xpb grd ologit
mrec grd ologit_grid_o1 3 "margins, at(x1 = (-1 0 1)) predict(outcome(1))"
mrec grd ologit_grid_o5 3 "margins, at(x1 = (-1 0 1)) predict(outcome(5))"
use "validation/data/sim_tobit.dta", clear
tobit contrib_pct x1 x2 i.f1, ll(0) ul(15) `TOL'
xpb grd tobit
mrec grd tobit_grid_ystar 3 "margins, at(x1 = (-1 0 1)) predict(ystar(0,15))"
mrec grd tobit_grid_e 3 "margins, at(x1 = (-1 0 1)) predict(e(0,15))"
mrec grd tobit_grid_pr 3 "margins, at(x1 = (-1 0 1)) predict(pr(0,15))"

* ---------------------------------------------------------------- Q-E3
use "validation/data/sim_count.dta", clear
poisson late_payments x1 x2 i.f1, exposure(months_observed) `TOL'
xpb frq poisson
forvalues k = 0/3 {
    predict double p`k', pr(`k')
    summarize p`k', meanonly
    xp frq poisson pr_`k' `=r(mean)' ""
}
predict double pge4, pr(4, .)
summarize pge4, meanonly
xp frq poisson pr_ge4 `=r(mean)' ""
nbreg late_payments x1 x2 i.f1, exposure(months_observed) `TOL'
xpb frq nbreg
predict double nge4, pr(4, .)
summarize nge4, meanonly
xp frq nbreg pr_ge4 `=r(mean)' ""
summarize nge4 [aw = w], meanonly
xp frq nbreg pr_ge4_w `=r(mean)' ""
foreach m in zip zinb {
    `m' late_payments_zi x1 x2 i.f1, inflate(x2 i.f1) exposure(months_observed) `TOL'
    xpb frq `m'
    predict double `m'0, pr(0)
    summarize `m'0, meanonly
    xp frq `m' pr_0 `=r(mean)' ""
    predict double `m'ge4, pr(4, .)
    summarize `m'ge4, meanonly
    xp frq `m' pr_ge4 `=r(mean)' ""
}

* ---------------------------------------------------------------- Q-K1 to Q-K3
use "validation/data/sim_binary.dta", clear
foreach m in logit probit {
    `m' ybin x1 x2 i.f1, `TOL'
    lrec `m'_oim ""
    predict double lhat, xb
    gen double lhat2 = lhat^2
    lhand `m'_hand_oim `m' ybin "" "`TOL'"
    lhand `m'_hand_robust `m' ybin "" "vce(robust) `TOL'"
    `m' ybin x1 x2 i.f1, vce(robust) `TOL'
    lrec `m'_robust_default ""
    lrec `m'_robust_typed "vce(robust)"
    `m' ybin x1 x2 i.f1, vce(cluster cluster_id) `TOL'
    lrec `m'_cluster_default ""
    lrec `m'_cluster_typed "vce(cluster cluster_id)"
    drop lhat lhat2
    `m' ybin x1 x2 i.f1 [pw = w], `TOL'
    lrec `m'_pw_default ""
    predict double lhat, xb
    gen double lhat2 = lhat^2
    lhand `m'_hand_pw `m' ybin "[pw = w]" "`TOL'"
    lhand `m'_hand_now `m' ybin "" "`TOL'"
    drop lhat lhat2
}
use "validation/data/sim_fractional.dta", clear
fracreg logit stock_share x1 x2 i.f1
lrec fracreg ""
use "validation/data/sim_count.dta", clear
poisson late_payments x1 x2 i.f1, exposure(months_observed) `TOL'
predict double xb_off, xb
predict double xb_nooff, xb nooffset
gen double lnexp = ln(months_observed)
summarize xb_off, meanonly
local m1 = r(mean)
summarize xb_nooff, meanonly
xp lnk poisson_exp xb_minus_xbnooff `=`m1' - r(mean)' ""
summarize lnexp, meanonly
xp lnk poisson_exp mean_lnexp `=r(mean)' ""
lrec poisson_exp_default ""
lrec poisson_exp_typed "exposure(months_observed)"
gen double lhat = xb_off
gen double lhat2 = lhat^2
lhand poisson_hand_off_noexp poisson late_payments "" "`TOL'"
drop lhat lhat2
gen double lhat = xb_nooff
gen double lhat2 = lhat^2
lhand poisson_hand_nooff_exp poisson late_payments "" "exposure(months_observed) `TOL'"
drop lhat lhat2
nbreg late_payments x1 x2 i.f1, exposure(months_observed) `TOL'
lrec nbreg_exp_default ""
use "validation/data/sim_tobit.dta", clear
tobit contrib_pct x1 x2 i.f1, ll(0) ul(15) `TOL'
lrec tobit_default ""
lrec tobit_typed "ll(0) ul(15)"
intreg contrib_lo contrib_hi x1 x2 i.f1, `TOL'
lrec intreg ""
use "validation/data/sim_truncated.dta", clear
* truncreg does not converge at tolerance(1e-14) here (r(430)); Stata's defaults suffice for this question
truncreg assets_k x1 x2 i.f1, ll(250)
lrec truncreg_default ""
lrec truncreg_typed "ll(250)"
use "validation/data/sim_ordinal.dta", clear
ologit y_ord x1 x2 i.f1, `TOL'
lrec ologit ""
oprobit y_ord x1 x2 i.f1, `TOL'
lrec oprobit ""

* ---------------------------------------------------------------- Q-P1
use "validation/data/sim_terms_count.dta", clear
poisson ynonint x1 x2 i.f1, `TOL'
xpb gof poisson_ni
quietly estat gof
foreach s in chi2_d p_d chi2_p p_p df {
    xp gof poisson_ni `s' `=r(`s')' ""
}

frame R: save "`out'/v12_stata_margins.dta", replace
log close v12
