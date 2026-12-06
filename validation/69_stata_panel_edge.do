* 69_stata_panel_edge.do
*
* The edge cases of the Panel Regression analysis in Stata (PANEL_SPEC.md,
* Section 4, "The edge cases"): for each case of sim_panel_edge, what xtset,
* xtreg and regress do (return code, messages through the return code and N),
* and, where a fit exists, the fit itself, judged against script 69b's R
* reference by script 72. It runs once: its file is a reference file, written
* without replace and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\69_stata_panel_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none.
*
* Reads   validation/data/sim_panel_edge.dta (script 68), or the one in the
*         folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/69_stata_panel_edge.log
*         <refdir>/stata_panel_edge_behavior.dta (long form: case, fit, term,
*         col, quantity, value, strvalue); <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log goes to the same folder when RAIDERMETRICS_REF_DIR is set
*
* The fits (fit column): fe = xtreg y income_k debt_ratio i.employment, fe;
* re = xtreg y income_k debt_ratio educ_yrs i.employment i.region, re sa;
* pool = regress on the re covariates; fd = regress D.y D.income_k
* D.debt_ratio D.emp2 D.emp3; each model-based unless the case says
* otherwise. y is savings_pct. Recorded for every fit: rc, N, N_g, and when
* rc is 0, e(b), e(V), sigma_u, sigma_e, rho, r2_w, F_f (fe), chi2_mundlak
* (cre). The cases:
*   dup         xtset household year (r(451) expected); xtset household then
*               fe (Stata fits all rows)
*   noninteger  xtset household year
*   step2       xtset household year then fd (no observations); xtset with
*               delta(2) then fd (judged); fe (judged)
*   nopairs     fd
*   singletons  fe; re
*   oneunit     fe; re
*   negsu       re on income_k debt_ratio (judged: sigma_u 0, equal to
*               pooled); pool; xttest0
*   hneg        fe and re on income_k debt_ratio; hausman fe re plain,
*               sigmamore, sigmaless (judged)
*   tinv        fe on educ_yrs i.region; cre on educ_yrs i.region
*   wvary       fe [pw = hh_weight] (r(199) expected)
*   wzero       fe [pw = hh_weight] (judged; zero weights)
*   wneg        fe [pw = hh_weight] (r(402) expected)
*   constunit   fe; re (judged)
*   textunit    encode household_txt; fe (judged, equal to the numeric id's)
*   fewunits    fe vce(cluster household) (judged; 12 clusters)
*   missing     fe; re (judged; listwise, the row without a year left out)
*   collinear   fe and pool with extra = 2 income_k - 1 (judged, omitted)
*   constcov    fe and pool with extra = 5 (judged, omitted)
*   absentlevel fe; re (judged; employment level 1 absent)
* No random numbers are drawn.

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
capture confirm file "`refdir'/stata_panel_edge_behavior.dta"
if _rc == 0 {
    display as error "`refdir'/stata_panel_edge_behavior.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/69_stata_panel_edge.log", replace text name(pe)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

capture frame drop F_ref
frame create F_ref str16 case str16 fit str48 term str48 col str24 quantity double value str244 strvalue

capture program drop rpost
program define rpost
    args case fit term col quantity value strvalue
    frame post F_ref ("`case'") ("`fit'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "^xt_means:(.*)$") local nm = "mean:" + ustrregexs(1)
    else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    return local name "`nm'"
end

* Run a command, record its return code and, when it posted a fit, the fit
capture program drop efit
program define efit
    gettoken case 0 : 0
    gettoken fit 0 : 0
    display as text _n "==== `case' `fit': `0'"
    ereturn clear
    capture noisily `0'
    local rc = _rc
    rpost `case' `fit' "" "" rc `rc'
    if `rc' exit
    capture confirm matrix e(b)
    if _rc exit
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colfullnames `b'
    local k = colsof(`b')
    forvalues j = 1/`k' {
        local tj : word `j' of `names'
        canon `tj'
        local nj "`r(name)'"
        rpost `case' `fit' "`nj'" "" b `b'[1,`j']
        forvalues i = 1/`k' {
            local ti : word `i' of `names'
            canon `ti'
            rpost `case' `fit' "`r(name)'" "`nj'" V `V'[`i',`j']
        }
    }
    foreach s in N N_g N_clust sigma_u sigma_e rho r2_w r2 F_f chi2_mundlak df_mundlak theta df_r {
        capture confirm scalar e(`s')
        if !_rc rpost `case' `fit' "" "" `s' e(`s')
    }
end

use "`datadir'/sim_panel_edge.dta", clear
generate byte emp2 = employment == 2
generate byte emp3 = employment == 3
local XT "income_k debt_ratio i.employment"
local XA "income_k debt_ratio educ_yrs i.employment i.region"
local FD "D.income_k D.debt_ratio D.emp2 D.emp3"
tempfile all
save `all'

capture program drop pick
program define pick
    args c f
    use "`f'", clear
    keep if case == "`c'"
    sort household year
end

pick dup `all'
efit dup xtset xtset household year
efit dup xtset_id xtset household
efit dup fe xtreg savings_pct `XT', fe

pick noninteger `all'
efit noninteger xtset xtset household year

pick step2 `all'
efit step2 xtset xtset household year
efit step2 fd regress D.savings_pct `FD'
efit step2 xtset_d2 xtset household year, delta(2)
efit step2 fd_d2 regress D.savings_pct `FD'
efit step2 fe xtreg savings_pct `XT', fe

pick nopairs `all'
xtset household year
efit nopairs fd regress D.savings_pct `FD'

pick singletons `all'
xtset household year
efit singletons fe xtreg savings_pct `XT', fe
efit singletons re xtreg savings_pct `XA', re sa

pick oneunit `all'
xtset household year
efit oneunit fe xtreg savings_pct `XT', fe
efit oneunit re xtreg savings_pct `XA', re sa

pick negsu `all'
xtset household year
efit negsu re xtreg savings_pct income_k debt_ratio, re sa
capture noisily xttest0
local xrc = _rc
local lm = r(lm)
local lmp = r(p)
rpost negsu xttest0 "" "" rc `xrc'
rpost negsu xttest0 "" "" lm `lm'
rpost negsu xttest0 "" "" lm_p `lmp'
efit negsu pool regress savings_pct income_k debt_ratio

pick hneg `all'
xtset household year
efit hneg fe xtreg savings_pct income_k debt_ratio, fe
estimates store fe
efit hneg re xtreg savings_pct income_k debt_ratio, re sa
estimates store re
foreach v in plain sigmamore sigmaless {
    local opt = cond("`v'" == "plain", "", ", `v'")
    capture noisily hausman fe re `opt'
    local hc = r(chi2)
    local hd = r(df)
    local hp = r(p)
    rpost hneg haus_`v' "" "" chi2 `hc'
    rpost hneg haus_`v' "" "" df `hd'
    rpost hneg haus_`v' "" "" p `hp'
}
estimates drop _all

pick tinv `all'
xtset household year
efit tinv fe xtreg savings_pct educ_yrs i.region, fe
efit tinv cre xtreg savings_pct educ_yrs i.region, cre sa

pick wvary `all'
xtset household year
efit wvary fe xtreg savings_pct `XT' [pweight = hh_weight], fe

pick wzero `all'
xtset household year
efit wzero fe xtreg savings_pct `XT' [pweight = hh_weight], fe

pick wneg `all'
xtset household year
efit wneg fe xtreg savings_pct `XT' [pweight = hh_weight], fe

pick constunit `all'
xtset household year
efit constunit fe xtreg savings_pct `XT', fe
efit constunit re xtreg savings_pct `XA', re sa

pick textunit `all'
encode household_txt, generate(hh)
xtset hh year
efit textunit fe xtreg savings_pct `XT', fe

pick fewunits `all'
xtset household year
efit fewunits fe xtreg savings_pct `XT', fe vce(cluster household)

pick missing `all'
* the row with year missing is left out, as the module's listwise deletion
* (the time variable among its columns) leaves it out
efit missing fe xtreg savings_pct `XT' if !missing(year), fe i(household)
efit missing re xtreg savings_pct `XA' if !missing(year), re sa i(household)

pick collinear `all'
xtset household year
efit collinear fe xtreg savings_pct `XT' extra, fe
efit collinear pool regress savings_pct `XA' extra

pick constcov `all'
xtset household year
efit constcov fe xtreg savings_pct `XT' extra, fe
efit constcov pool regress savings_pct `XA' extra

pick absentlevel `all'
xtset household year
efit absentlevel fe xtreg savings_pct `XT', fe
efit absentlevel re xtreg savings_pct `XA', re sa

frame F_ref {
    compress
    display "reference rows: " _N
    save "`refdir'/stata_panel_edge_behavior.dta"
}
display "Done"
log close pe
