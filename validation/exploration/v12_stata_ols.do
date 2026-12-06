* v12_stata_ols.do
*
* Exploratory, for phase V1 of version 1.2.0: Linear Regression's diagnostics
* in Stata, DIAGNOSTICS_SPEC.md Section 10, questions Q-L1 to Q-L6. Nothing it
* writes is a reference file. It writes only to the folder named by the
* environment variable V12_OUT, which must be set and lie outside the
* repository. v12_r_ols.R reads its results and judges each question against
* the specification.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   $env:V12_OUT = "%USERPROFILE%\Desktop\jamovi_dev\v1_work\explore"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\v12_stata_ols.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, v12_stata_ols.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Reads   validation/data/sim_ols_pw.dta, sim_terms_ols.dta
* Writes  <V12_OUT>/v12_stata_ols_run.log   this script's own log
*         <V12_OUT>/v12_stata_ols.dta       long form: section, case,
*                                           quantity, value, strvalue
*         <V12_OUT>/v12_ols_norm_data.csv   the residual samples of Q-L3,
*                                           for R's shapiro.test()
*         <V12_OUT>/v12_ols_terms_resid.csv the residuals and fitted values
*                                           of the Q-L4 to Q-L6 models
*         <V12_OUT>/v12_stata_sources.txt   the ado source of sktest, swilk,
*                                           qnorm and the estat subcommands,
*                                           for transcribing their formulas
*
* Sections
*   wt   Q-L1: each test after regress [pw = w] and [aw = w]: the return code
*        and the statistic
*   se   Q-L2: each test after vce(robust), vce(cluster), vce(hc3), against
*        the classical fit
*   n    Q-L3: sktest (with and without noadjust) and swilk at n = 3, 4, 7, 8,
*        19, 20, 2000, 2001 and 5000
*   trm  Q-L4: estat imtest, white and estat vif with x, x^2, x*z, a factor x
*        covariate and a 3-level factor; and with a collinear column omitted
*   rst  Q-L5: estat ovtest with a two-valued regressor (few fitted values) and
*        with a covariate scaled by 1e8
*   tr   Q-L6: every test on ln(ypos) and asinh(yihs) as the outcome
* Random numbers: Q-L3's n = 2001 and 5000 samples, seed 20261121.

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
log using "`out'/v12_stata_ols_run.log", replace text name(v12)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

capture frame drop R
frame create R str8 section str32 case str32 quantity double value str244 strvalue
capture program drop xp
program define xp
    args section case quantity value strvalue
    frame post R ("`section'") ("`case'") ("`quantity'") (`value') (`"`strvalue'"')
end

* Every test after the current regress: return code and statistics
capture program drop alltests
program define alltests
    args section case
    capture noisily estat hettest, iid
    xp `section' `case' bp_fit_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' bp_fit_chi2 `=r(chi2)' ""
        xp `section' `case' bp_fit_df `=r(df)' ""
        xp `section' `case' bp_fit_p `=r(p)' ""
    }
    capture noisily estat hettest, rhs iid
    xp `section' `case' bp_rhs_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' bp_rhs_chi2 `=r(chi2)' ""
        xp `section' `case' bp_rhs_df `=r(df)' ""
    }
    capture noisily estat imtest, white
    xp `section' `case' white_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' white_chi2 `=r(chi2)' ""
        xp `section' `case' white_df `=r(df)' ""
        xp `section' `case' white_p `=r(p)' ""
    }
    capture noisily estat vif
    xp `section' `case' vif_rc `=_rc' ""
    if _rc == 0 {
        local k = 1
        while "`r(name_`k')'" != "" {
            xp `section' `case' vif_`k' `=r(vif_`k')' "`r(name_`k')'"
            local ++k
        }
    }
    capture noisily estat ovtest
    xp `section' `case' reset_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' reset_F `=r(F)' ""
        xp `section' `case' reset_df `=r(df)' ""
        xp `section' `case' reset_df_r `=r(df_r)' ""
        xp `section' `case' reset_p `=r(p)' ""
    }
end

* The normality tests on a variable, optionally weighted
capture program drop normtests
program define normtests
    args section case v wexp
    capture noisily sktest `v' `wexp'
    xp `section' `case' sk_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' sk_p_skew `=r(P_skew)' ""
        xp `section' `case' sk_p_kurt `=r(P_kurt)' ""
        xp `section' `case' sk_chi2_adj `=r(chi2_adj)' ""
        xp `section' `case' sk_p_chi2 `=r(P_chi2)' ""
    }
    capture noisily sktest `v' `wexp', noadjust
    xp `section' `case' skna_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' skna_chi2 `=r(chi2)' ""
        xp `section' `case' skna_p_chi2 `=r(P_chi2)' ""
    }
    capture noisily swilk `v' `wexp'
    xp `section' `case' sw_rc `=_rc' ""
    if _rc == 0 {
        xp `section' `case' sw_W `=r(W)' ""
        xp `section' `case' sw_z `=r(z)' ""
        xp `section' `case' sw_p `=r(p)' ""
        xp `section' `case' sw_N `=r(N)' ""
    }
end

* ---------------------------------------------------------------- sources
* The ado source of the commands whose formulas Section 3 transcribes
tempname src
file open `src' using "`out'/v12_stata_sources.txt", write text replace
foreach f in sktest.ado swilk.ado qnorm.ado regress_estat.ado estat_hettest.ado _estat_hettest.ado ///
    estat_imtest.ado _estat_imtest.ado estat_ovtest.ado _estat_ovtest.ado estat_vif.ado _estat_vif.ado ///
    roctab.ado lroc.ado lsens.ado estat_gof.ado logistic_estat.ado _estat_gof.ado linktest.ado {
    capture findfile `f'
    if _rc {
        file write `src' "===== `f': not found =====" _n
        continue
    }
    local fn "`r(fn)'"
    file write `src' "===== `f' (`fn') =====" _n
    tempname fh
    file open `fh' using "`fn'", read text
    file read `fh' line
    while r(eof) == 0 {
        file write `src' `"`macval(line)'"' _n
        file read `fh' line
    }
    file close `fh'
}
file close `src'

* ---------------------------------------------------------------- Q-L1, Q-L2
use "validation/data/sim_ols_pw.dta", clear
regress y x1 x2 i.f1
alltests se classical
predict double e_cl, residuals
normtests se classical e_cl ""
foreach v in robust "cluster cluster_id" hc3 {
    local c = word("`v'", 1)
    regress y x1 x2 i.f1, vce(`v')
    alltests se `c'
}
regress y x1 x2 i.f1 [pw = w]
alltests wt pw
predict double e_pw, residuals
normtests wt pw e_pw "[aw = w]"
capture noisily qnorm e_pw [aw = w]
xp wt pw qnorm_aw_rc `=_rc' ""
regress y x1 x2 i.f1 [aw = w]
alltests wt aw
predict double e_aw, residuals
normtests wt aw e_aw "[aw = w]"
capture noisily swilk e_aw [fw = cluster_id]
xp wt aw swilk_fw_rc `=_rc' ""

* ---------------------------------------------------------------- Q-L3
preserve
keep e_cl
gen long row = _n
tempfile base
save `base'
restore
foreach n in 3 4 7 8 19 20 2000 {
    preserve
    use `base', clear
    keep if row <= `n'
    normtests n n`n' e_cl ""
    restore
}
set seed 20261121
foreach n in 2001 5000 {
    preserve
    clear
    set obs `n'
    gen double e_cl = rnormal()
    normtests n n`n' e_cl ""
    gen long row = _n
    gen int n = `n'
    tempfile s`n'
    save `s`n''
    restore
}
preserve
use `base', clear
gen int n = 2000
append using `s2001'
append using `s5000'
export delimited n row e_cl using "`out'/v12_ols_norm_data.csv", replace
restore

* ---------------------------------------------------------------- Q-L4, Q-L5, Q-L6
use "validation/data/sim_terms_ols.dta", clear
* x, x^2, x*z, a factor x covariate and a 3-level factor
regress y x1 x2 c.x1#c.x1 c.x1#c.x2 i.f1 i.f1#c.x2
alltests trm terms
predict double e_trm, residuals
predict double yh_trm, xb
* an omitted collinear column
gen double x1dup = 2 * x1
regress y x1 x2 x1dup i.f1
alltests trm collinear
predict double e_col, residuals
* RESET with a two-valued regressor, and with x1 scaled by 1e8
regress y treat
alltests rst twovalued
gen double x1big = x1 * 1e8
regress y x1big x2 i.f1
alltests rst scaled
regress y x1 x2 i.f1
alltests rst unscaled
* a transformed outcome
gen double lny = ln(ypos)
gen double ihsy = asinh(yihs)
regress lny x1 x2 i.f1
alltests tr log
predict double e_log, residuals
normtests tr log e_log ""
regress ihsy x1 x2 i.f1
alltests tr ihs
predict double e_ihs, residuals
normtests tr ihs e_ihs ""
gen long row = _n
export delimited row e_trm yh_trm e_col e_log e_ihs using "`out'/v12_ols_terms_resid.csv", replace

frame R: save "`out'/v12_stata_ols.dta", replace
log close v12
