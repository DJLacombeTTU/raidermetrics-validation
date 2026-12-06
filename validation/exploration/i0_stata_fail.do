* i0_stata_fail.do
*
* Exploratory, for the interval regression analysis (TOBIT_SPEC.md, Phase I0):
* what Stata's -intreg- does on samples of i0_r_existence.R whose MLE the
* proposed rule says does not exist, up to 3 per design and code (sigma -> 0,
* sigma -> infinity, separation, a perfect fit), at the tight tolerances and
* at the defaults. Nothing it writes is a reference. It writes only to the
* folder named by the environment variable I0_OUT, which must be set and lie
* outside the repository. Run in batch mode from the repository root after
* i0_r_existence.R (CLAUDE.md, Environment):
*   $env:I0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\i0_work"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\i0_stata_fail.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, i0_stata_fail.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Add-ons: none. The recording programs are in i0_stata_lib.do.
*
* Reads   <I0_OUT>/i0_exist_fail.dta (sample, design, rep, code, lo, hi, x1,
*         x2, f1, w)
* Writes  <I0_OUT>/i0_stata_fail_run.log   this script's own log
*         <I0_OUT>/i0_stata_fail.dta       long form, as i0_stata_results.dta;
*                                          case s<sample>, part = the design
*
* The model of each design (i0_r_existence.R): x1 x2, with i.f1 in designs 2,
* 5 and 11, the intercept only in design 12, [pw = w] in design 10.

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
log using "`out'/i0_stata_fail_run.log", replace text name(i0)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

do validation/exploration/i0_stata_lib.do

use "`out'/i0_exist_fail.dta", clear
quietly summarize sample
local S = r(max)
forvalues s = 1/`S' {
    quietly summarize design if sample == `s'
    local d = r(min)
    quietly levelsof code if sample == `s', local(cd) clean
    quietly summarize rep if sample == `s'
    local r = r(min)
    gen byte in_s = sample == `s'
    local rhs "x1 x2"
    if inlist(`d', 2, 5, 11) local rhs "x1 x2 i.f1"
    if `d' == 12 local rhs ""
    local wt ""
    if `d' == 10 local wt "[pw = w]"
    rp d`d' s`s' design "" `d'
    rp d`d' s`s' rep "" `r'
    rp d`d' s`s' code "" . "`cd'"
    efit d`d' s`s' intreg lo hi `rhs' if in_s `wt', `TOL'
    rp d`d' s`s'_def design "" `d'
    efit d`d' s`s'_def intreg lo hi `rhs' if in_s `wt'
    drop in_s
}

frame change res
compress
save "`out'/i0_stata_fail.dta", replace
frame change default
display "Done: " c(current_date) " " c(current_time)
log close i0
