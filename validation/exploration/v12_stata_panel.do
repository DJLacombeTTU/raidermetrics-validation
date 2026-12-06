* v12_stata_panel.do
*
* Exploratory, for phase V1 of version 1.2.0: Panel Regression in Stata,
* DIAGNOSTICS_SPEC.md Section 10, questions Q-PN1 to Q-PN3. Nothing it writes
* is a reference file. It writes only to the folder named by the environment
* variable V12_OUT (outside the repository). v12_r_panel.R reads its results
* and judges each question against the specification.
* Run in batch mode from the repository root, as v12_stata_ols.do. The batch
* log is scanned and deleted as CONVENTIONS 7 says.
*
* Add-ons: xtserial (DIAGNOSTICS_SPEC.md Section 10.0), checked against its
* recorded SHA-256 by rm_check_ado (validation/stata_ado_lib.do).
*
* Reads   validation/data/sim_panel.dta, sim_panel_unbal.dta
* Writes  <V12_OUT>/v12_stata_panel_run.log  this script's own log
*         <V12_OUT>/v12_stata_panel.dta      long form: section, case,
*                                            quantity, value, strvalue
*         <V12_OUT>/v12_panel_biennial.csv   the time-step-2 panel of Q-PN1
*
* Sections
*   ser  Q-PN1: xtserial and the same two regressions by hand, on the
*        balanced panel, the unbalanced panel (gaps), a panel with a time
*        step of 2 (tsset ..., delta(2)), with time dummies given as
*        variables, and with a product; xtserial with weights
*   mp   Q-PN2: margins, at(income_k = (20 40 60)) after xtreg fe, xtreg re
*        sa, xtreg be, regress (pooled) and regress on first differences;
*        the coefficients, so that R can tell which prediction margins uses
*   el   Q-PN3: margins, eyex(), dyex(), eydx() of income_k after the same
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
log using "`out'/v12_stata_panel_run.log", replace text name(v12)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

include validation/stata_ado_lib.do
local sha_xtserial "2bc97e5e67748a1dc10b1ac4e4871541e7b4b129eb387df3a45bec8d32dbebdb"
rm_check_ado xtserial `sha_xtserial' `adodir'
which xtserial

capture frame drop R
frame create R str8 section str32 case str40 quantity double value str244 strvalue
capture program drop xp
program define xp
    args section case quantity value strvalue
    frame post R ("`section'") ("`case'") ("`quantity'") (`value') (`"`strvalue'"')
end
* xtserial and the two regressions by hand, on the current tsset data
capture program drop serrec
program define serrec
    args case vars
    capture noisily xtserial `vars'
    local rc = _rc
    xp ser `case' xtserial_rc `rc' ""
    if `rc' == 0 {
        xp ser `case' F `=r(F)' ""
        xp ser `case' df `=r(df)' ""
        xp ser `case' df_r `=r(df_r)' ""
        xp ser `case' p `=r(p)' ""
        xp ser `case' corr `=r(corr)' ""
    }
    tempvar e
    quietly regress d.(`vars'), noconstant cluster(household)
    quietly predict double `e', residuals
    quietly regress `e' l.`e', noconstant cluster(household)
    xp ser `case' hand_rho `=_b[l.`e']' ""
    xp ser `case' hand_se `=_se[l.`e']' ""
    xp ser `case' hand_N `=e(N)' ""
    xp ser `case' hand_G `=e(N_clust)' ""
    quietly test l.`e' == -.5
    xp ser `case' hand_F `=r(F)' ""
    xp ser `case' hand_df_r `=r(df_r)' ""
end
capture program drop mrec
program define mrec
    args case
    tempname b
    matrix `b' = e(b)
    local names : colnames `b'
    forvalues j = 1/`=colsof(`b')' {
        local nm : word `j' of `names'
        xp mp `case' b_`j' `=`b'[1,`j']' "`nm'"
    }
    capture noisily margins, at(income_k = (20 40 60))
    local rc = _rc
    xp mp `case' margins_rc `rc' ""
    if `rc' == 0 {
        tempname t
        matrix `t' = r(table)
        forvalues j = 1/3 {
            xp mp `case' pm_`j' `=`t'[1,`j']' ""
        }
        xp mp `case' predict_opt 0 "`r(predict_label)'"
    }
    foreach k in eyex dyex eydx {
        capture noisily margins, `k'(income_k)
        local rc = _rc
        xp el `case' `k'_rc `rc' ""
        if `rc' == 0 {
            tempname t
            matrix `t' = r(table)
            xp el `case' `k' `=`t'[1,1]' ""
            xp el `case' `k'_se `=`t'[2,1]' ""
        }
    }
end

* ---------------------------------------------------------------- Q-PN1
use "validation/data/sim_panel.dta", clear
xtset household year
serrec balanced "savings_pct income_k debt_ratio"
gen double incdebt = income_k * debt_ratio
serrec product "savings_pct income_k debt_ratio incdebt"
tab year, gen(yd)
serrec timedummies "savings_pct income_k debt_ratio yd2 yd3 yd4 yd5 yd6"
capture noisily xtserial savings_pct income_k debt_ratio [pw = hh_weight]
xp ser weights xtserial_rc `=_rc' ""
capture noisily xtserial savings_pct income_k i.employment
xp ser factorvar xtserial_rc `=_rc' ""
* ---------------------------------------------------------------- Q-PN2, Q-PN3
xtreg savings_pct income_k debt_ratio, fe
mrec fe
xtreg savings_pct income_k debt_ratio, re sa
mrec re
xtreg savings_pct income_k debt_ratio, be
mrec be
regress savings_pct income_k debt_ratio
mrec pooled
regress d.savings_pct d.income_k d.debt_ratio
xp mp fd b_1 `=_b[d.income_k]' "D.income_k"
xp mp fd b_3 `=_b[_cons]' "_cons"
capture noisily margins, at(d.income_k = (1 2 3))
xp mp fd margins_dvar_rc `=_rc' ""
gen double dinc = d.income_k
gen double ddebt = d.debt_ratio
gen double dsav = d.savings_pct
regress dsav dinc ddebt
capture noisily margins, eyex(dinc)
local rc = _rc
xp el fd eyex_rc `rc' ""
if `rc' == 0 {
    xp el fd eyex `=r(table)[1,1]' ""
}

* the unbalanced panel (gaps)
use "validation/data/sim_panel_unbal.dta", clear
xtset household year
serrec unbalanced "savings_pct income_k debt_ratio"
* a time step of 2: the even years of the balanced panel, tsset with delta(2)
use "validation/data/sim_panel.dta", clear
keep if mod(year, 2) == 0
xtset household year, delta(2)
serrec biennial "savings_pct income_k debt_ratio"
export delimited household year savings_pct income_k debt_ratio using "`out'/v12_panel_biennial.csv", replace
xtset household year
capture noisily xtserial savings_pct income_k debt_ratio
xp ser biennial_delta1 xtserial_rc `=_rc' ""

frame R: save "`out'/v12_stata_panel.dta", replace
log close v12
