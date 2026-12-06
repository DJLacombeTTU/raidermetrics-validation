* i0_stata_intreg.do
*
* Exploratory, for the interval regression analysis (TOBIT_SPEC.md, Phase I0):
* Stata's -intreg- on the survey bands of sim_tobit (contrib_lo, contrib_hi)
* and on data mixing points, intervals and left- and right-open rows; its OIM,
* robust and cluster variances and probability weights, log likelihood and
* model test; how it treats rows with both bounds missing, with lo > hi and
* with lo = hi; what it does when the MLE does not exist (sigma -> 0, sigma
* -> infinity, a level or covariate that predicts the open side); and
* predict and margins after it (xb, e(a,b), ystar(a,b), pr(a,b), with fixed
* and variable limits, AMEs, MEMs and average predictions). Nothing it writes
* is a reference. It writes only to the folder named by the environment
* variable I0_OUT, which must be set and lie outside the repository, and
* reads the data validation/exploration/i0_r_data.R wrote there.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   $env:I0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\i0_work"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\i0_stata_intreg.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, i0_stata_intreg.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Add-ons: none (intreg, tobit, regress, margins and predict are Stata's own).
* The recording programs are in validation/exploration/i0_stata_lib.do.
*
* Reads   validation/data/sim_tobit.dta
*         <I0_OUT>/i0_mixed.dta, <I0_OUT>/i0_edge.dta (i0_r_data.R)
* Writes  <I0_OUT>/i0_stata_intreg_run.log   this script's own log
*         <I0_OUT>/i0_stata_results.dta      long form: part, case, quantity,
*                                            term, value, strvalue
*         <I0_OUT>/i0_stata_pred.dta         sim_tobit with Stata's row-level
*                                            predictions after the band fit
*
* Parts
*   a  the bands of sim_tobit: every SE type and weights; the constant-only
*      fit; tobit on contrib_pct for comparison
*   b  the mixed data: every SE type and weights
*   c  the existence and edge cases, at the tight tolerances and the defaults
*   d  predict and margins after the band fit

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local out : env I0_OUT
if "`out'" == "" {
    display as error "I0_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture log close _all
log using "`out'/i0_stata_intreg_run.log", replace text name(i0)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
which intreg

* ------------------------------------------------------------------ results
do validation/exploration/i0_stata_lib.do

* ===================================================================== a  the bands of sim_tobit
use validation/data/sim_tobit.dta, clear
assert _N == 2000
gen long row = _n
quietly count if missing(contrib_lo) & !missing(contrib_hi)
rp data band n_left "" r(N)
quietly count if !missing(contrib_lo) & missing(contrib_hi)
rp data band n_right "" r(N)
quietly count if !missing(contrib_lo) & !missing(contrib_hi)
rp data band n_interval "" r(N)
efit a i_band intreg contrib_lo contrib_hi x1 x2 i.f1, `TOL'
estimates store i_band
efit a i_band_def intreg contrib_lo contrib_hi x1 x2 i.f1
efit a i_band_rob intreg contrib_lo contrib_hi x1 x2 i.f1, vce(robust) `TOL'
estimates store i_band_rob
efit a i_band_cl intreg contrib_lo contrib_hi x1 x2 i.f1, vce(cluster cluster_id) `TOL'
estimates store i_band_cl
efit a i_band_pw intreg contrib_lo contrib_hi x1 x2 i.f1 [pw = w], `TOL'
estimates store i_band_pw
efit a i_band_pw_cl intreg contrib_lo contrib_hi x1 x2 i.f1 [pw = w], vce(cluster cluster_id) `TOL'
estimates store i_band_pw_cl
efit a i_band0 intreg contrib_lo contrib_hi, `TOL'
efit a t_pct tobit contrib_pct x1 x2 i.f1, ll(0) ul(15) `TOL'
efit a ols_pct regress contrib_pct x1 x2 i.f1
gen double mid = cond(missing(contrib_lo), 0, cond(missing(contrib_hi), 15, (contrib_lo + contrib_hi) / 2))
efit a ols_mid regress mid x1 x2 i.f1
efit a ols_mid_rob regress mid x1 x2 i.f1, vce(robust)

* ===================================================================== d  predict and margins (on the band fit)
rmarg d i_band default ", dydx(*)"
rmarg4 d i_band 0 15 ""
rmarg4 d i_band contrib_lo contrib_hi _var
rmarg4 d i_band 3 6 _row1
rmarg4 d i_band_rob 0 15 ""
rmarg4 d i_band_pw 0 15 ""
estimates restore i_band
predict double p_xb, xb
predict double p_e, e(0, 15)
predict double p_ystar, ystar(0, 15)
predict double p_pr, pr(0, 15)
predict double p_e_var, e(contrib_lo, contrib_hi)
predict double p_ystar_var, ystar(contrib_lo, contrib_hi)
predict double p_pr_var, pr(contrib_lo, contrib_hi)
save "`out'/i0_stata_pred.dta", replace

* ===================================================================== b  the mixed data
use "`out'/i0_mixed.dta", clear
assert _N == 2000
efit b i_mix intreg lo hi x1 x2 i.f1, `TOL'
efit b i_mix_def intreg lo hi x1 x2 i.f1
efit b i_mix_rob intreg lo hi x1 x2 i.f1, vce(robust) `TOL'
efit b i_mix_cl intreg lo hi x1 x2 i.f1, vce(cluster cluster_id) `TOL'
efit b i_mix_pw intreg lo hi x1 x2 i.f1 [pw = w], `TOL'
efit b i_mix_pw_cl intreg lo hi x1 x2 i.f1 [pw = w], vce(cluster cluster_id) `TOL'
efit b i_mix0 intreg lo hi, `TOL'

* ===================================================================== c  existence and edge cases
use "`out'/i0_edge.dta", clear
* one indicator per case (efit's parsing drops the quotes of a string
* condition)
levelsof case, local(cases)
foreach c of local cases {
    gen byte in_`c' = case == "`c'"
}
foreach c in ed_missing ed_order {
    efit c `c' intreg lo hi x1 x2 i.f1 if in_`c', `TOL'
    efit c `c'_def intreg lo hi x1 x2 i.f1 if in_`c'
}
efit c ex_sig0 intreg lo hi x1 if in_ex_sig0, `TOL'
efit c ex_sig0_def intreg lo hi x1 if in_ex_sig0
foreach c in ex_const ex_gap ex_cs ex_cs2 ex_pf ex_pf_neg {
    efit c `c' intreg lo hi x1 x2 if in_`c', `TOL'
    efit c `c'_def intreg lo hi x1 x2 if in_`c'
}
efit c ex_lev intreg lo hi x1 x2 i.f1 if in_ex_lev, `TOL'
efit c ex_lev_def intreg lo hi x1 x2 i.f1 if in_ex_lev
efit c ex_split intreg lo hi x1 x2 xc if in_ex_split, `TOL'
efit c ex_split_def intreg lo hi x1 x2 xc if in_ex_split

* ------------------------------------------------------------------ save
frame change res
compress
save "`out'/i0_stata_results.dta", replace
frame change default
display "Done: " c(current_date) " " c(current_time)
log close i0
