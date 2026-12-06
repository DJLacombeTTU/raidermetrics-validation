* 100_stata_panel_predict.do
*
* Pipeline 100 (1.4.0, phase U3; IMPROVEMENTS_SPEC.md, Section 10.1, D-4 as
* settled at Stop 1): Stata's per-row values of the panel estimators whose
* linear prediction and residuals Panel Regression saves from 1.4.0
* (Section 5.4), for script 100b to compare with the module's. It runs once:
* its file is a reference file, written without replace and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\100_stata_panel_predict.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none (regress, xtreg with fe and re sa, and predict are Stata's
* own).
*
* Reads   validation/data/sim_panel.dta and sim_panel_unbal.dta (script 68),
*         or those in the folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/100_stata_panel_predict.log
*         <refdir>/stata_panel_predict.dta; <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log goes to the same folder
*         when RAIDERMETRICS_REF_DIR is set
*
* The model is the default model of script 70's grid (its *_model cases):
* savings_pct on income_k, debt_ratio, educ_yrs, i.employment and i.region;
* fixed effects on the time-varying income_k, debt_ratio and i.employment
* only, as the module omits the rest. No time effects, model-based SEs (the
* SEs do not enter a prediction). The cases, on data b (sim_panel, balanced)
* and u (sim_panel_unbal, gaps and singleton units):
*   pool      regress; predict xb and residuals (as e)
*   fe        xtreg, fe; predict xb, e and u
*   re        xtreg, re sa (the module's random effects: Swamy and Arora's
*             components in Baltagi and Chang's form, PANEL_SPEC.md, PD3 as
*             settled; the owner, 2026-12-02); predict xb, e and u
*   re_plain  xtreg, re (Stata's default components), on b only, for
*             information: whether its components and predictions equal
*             re sa's on a balanced panel (not judged by script 100b)
* Families (column family):
*   row   one row per data row, case and quantity (xb, e, u): household,
*         year, value
*   fit   N, N_g, sigma_u, sigma_e, rho, theta (balanced) or thta_min,
*         thta_5, thta_50, thta_95, thta_max (unbalanced), and _cons (b) of
*         each case
* xtreg has no iteration, so the tight-tolerance rule (rule 5 from 1.1.0)
* holds by construction. No random numbers are drawn.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
local datadir "validation/data"
if "`refdir'" != "" {
    local logdir = subinstr("`refdir'", "\", "/", .)
    local datadir "`logdir'"
}
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_panel_predict.dta"
if _rc == 0 {
    display as error "`refdir'/stata_panel_predict.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/100_stata_panel_predict.log", replace text name(pp)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "data folder `datadir'; reference folder `refdir'"
which xtreg
which xtreg_re

capture frame drop F_fit
frame create F_fit str4 family str4 data str12 case str16 quantity double value

* The fit scalars of the last estimation, and its _cons
capture program drop postfit
program define postfit
    args data case
    foreach s in N N_g sigma_u sigma_e rho theta thta_min thta_5 thta_50 thta_95 thta_max {
        capture confirm scalar e(`s')
        if !_rc frame post F_fit ("fit") ("`data'") ("`case'") ("`s'") (e(`s'))
    }
    frame post F_fit ("fit") ("`data'") ("`case'") ("_cons") (_b[_cons])
end

* The per-row values of the last estimation, appended to the file `rows'
capture program drop postrows
program define postrows
    args data case qs rows
    foreach q of local qs {
        preserve
        keep household year p_`q'
        rename p_`q' value
        generate str4 family = "row"
        generate str4 data = "`data'"
        generate str12 case = "`case'"
        generate str16 quantity = "`q'"
        capture confirm file "`rows'"
        if !_rc append using "`rows'"
        quietly save "`rows'", replace
        restore
    }
end

tempfile rows
local XA "income_k debt_ratio educ_yrs i.employment i.region"
local XT "income_k debt_ratio i.employment"
foreach D in b u {
    if "`D'" == "b" use "`datadir'/sim_panel.dta", clear
    else use "`datadir'/sim_panel_unbal.dta", clear
    xtset household year
    sort household year

    * pooled OLS
    regress savings_pct `XA'
    postfit `D' pool
    predict double p_xb, xb
    predict double p_e, residuals
    postrows `D' pool "xb e" "`rows'"
    drop p_*

    * fixed effects
    xtreg savings_pct `XT', fe
    postfit `D' fe
    predict double p_xb, xb
    predict double p_e, e
    predict double p_u, u
    postrows `D' fe "xb e u" "`rows'"
    drop p_*

    * random effects, the module's components
    xtreg savings_pct `XA', re sa
    postfit `D' re
    predict double p_xb, xb
    predict double p_e, e
    predict double p_u, u
    postrows `D' re "xb e u" "`rows'"
    drop p_*

    * random effects, Stata's default components (information, balanced
    * panel only)
    if "`D'" == "b" {
        xtreg savings_pct `XA', re
        postfit `D' re_plain
        predict double p_xb, xb
        predict double p_e, e
        predict double p_u, u
        postrows `D' re_plain "xb e u" "`rows'"
        drop p_*
    }
}

use "`rows'", clear
tempfile fits
frame F_fit: quietly save "`fits'"
append using "`fits'"
order family data case quantity household year value
sort family data case quantity household year
count
tabulate case quantity if family == "row"
list if family == "fit", noobs sepby(data case) abbreviate(16)
save "`refdir'/stata_panel_predict.dta"
log close pp
