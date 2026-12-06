* 90_stata_panel_serial.do
*
* The Stata references for Panel Regression's test for serial correlation
* (DIAGNOSTICS_SPEC.md, Section 4.4; pipeline 90): Wooldridge's test, by
* the two regressions xtserial runs (Drukker 2003), here written out. It runs
* once: its file is a reference file, written without replace, and never
* modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\90_stata_panel_serial.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: xtserial (DIAGNOSTICS_SPEC.md Section 10.0), checked by
* rm_check_ado (validation/stata_ado_lib.do), for a reported cross-check.
* Shared programs: validation/terms_stata_lib.do (the long form).
*
* Reads   validation/data/sim_panel.dta, sim_panel_unbal.dta,
*         sim_terms_panel.dta (committed); <datadir>/sim_diag_panel.dta
*         (script 87a), <datadir> the folder named by RAIDERMETRICS_REF_DIR
*         when it is set, otherwise validation/data
* Writes  <refdir>/stata_diag_panel.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 90_stata_panel_serial.log, to validation/output, or to the
*         same folder when RAIDERMETRICS_REF_DIR is set
*
* Each spec reloads its data (Section 11.2) and is xtset by its unit and
* time. Specs (family panel, model serial, case cluster):
*   balanced     savings_pct on income_k debt_ratio (sim_panel)
*   product      ... and incdebt = income_k debt_ratio (a product, differenced
*                as the difference of the product)
*   timedummies  ... and the year dummies yd2 to yd6, as variables
*   unbal        sim_panel_unbal (gaps; units with one or two consecutive
*                times drop out of the second regression)
*   biennial     the even years of sim_panel, xtset with delta(2)
*   terms        y on x1 x2 x1x2 lninc (sim_terms_panel, id and t)
*   diag         sim_diag_panel (AR(1) errors, rho 0.5; 20 units miss 2021)
* Block serial: regress d.(y x...), noconstant cluster(unit); its residuals
* e; regress e L.e, noconstant cluster(unit); test L.e = -.5: F, df, df_r,
* p, rho (the coefficient), se, N (rows of the second regression), G (its
* clusters). Block x_xtserial: xtserial's F, reported, not judged.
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
capture confirm file "`refdir'/stata_diag_panel.dta"
if _rc == 0 {
    display as error "`refdir'/stata_diag_panel.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/90_stata_panel_serial.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
include validation/stata_ado_lib.do
local sha_xtserial "2bc97e5e67748a1dc10b1ac4e4871541e7b4b129eb387df3a45bec8d32dbebdb"
rm_check_ado xtserial `sha_xtserial' `adodir'
which xtserial
include validation/terms_stata_lib.do
global T_FAM panel
global T_MODEL serial
global T_CASE cluster

capture program drop dser
program define dser
    args unit vars
    tempvar e
    quietly regress d.(`vars'), noconstant cluster(`unit')
    quietly predict double `e', residuals
    quietly regress `e' l.`e', noconstant cluster(`unit')
    tp serial "" "" "" rho _b[l.`e']
    tp serial "" "" "" se _se[l.`e']
    tp serial "" "" "" N e(N)
    tp serial "" "" "" G e(N_clust)
    quietly test l.`e' == -.5
    tp serial "" "" "" F r(F)
    tp serial "" "" "" df r(df)
    tp serial "" "" "" df_r r(df_r)
    tp serial "" "" "" p r(p)
    quietly xtserial `vars'
    tp x_xtserial "" "" "" F r(F)
end

local pv "savings_pct income_k debt_ratio"
global T_SPEC balanced
use "validation/data/sim_panel.dta", clear
xtset household year
dser household "`pv'"
global T_SPEC product
use "validation/data/sim_panel.dta", clear
xtset household year
gen double incdebt = income_k * debt_ratio
dser household "`pv' incdebt"
global T_SPEC timedummies
use "validation/data/sim_panel.dta", clear
xtset household year
forvalues y = 2020/2024 {
    gen double yd`=`y' - 2018' = (year == `y')
}
dser household "`pv' yd2 yd3 yd4 yd5 yd6"
global T_SPEC unbal
use "validation/data/sim_panel_unbal.dta", clear
xtset household year
dser household "`pv'"
global T_SPEC biennial
use "validation/data/sim_panel.dta", clear
keep if mod(year, 2) == 0
xtset household year, delta(2)
dser household "`pv'"
global T_SPEC terms
use "validation/data/sim_terms_panel.dta", clear
xtset id t
gen double x1x2 = x1 * x2
gen double lninc = ln(income)
dser id "y x1 x2 x1x2 lninc"
global T_SPEC diag
use "$D_DATADIR/sim_diag_panel.dta", clear
xtset household year
dser household "`pv'"

tsave "`refdir'/stata_diag_panel.dta"
log close ref
