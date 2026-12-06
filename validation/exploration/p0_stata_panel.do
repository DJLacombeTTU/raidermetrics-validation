* p0_stata_panel.do
*
* Exploratory, for the linear static panel analyses (PANEL_SPEC.md, Phase
* P0): pooled OLS (regress), fixed effects one-way and two-way, random
* effects (the default variance components and sa; mle), between (and wls),
* first differences (regress on D., with gaps), correlated random effects
* (xtreg, cre: factor covariates, time dummies, unbalanced panels, sa); the
* Hausman test (plain, sigmamore, sigmaless, robust fits), estat mundlak
* after re, fe and cre, xttest0; conventional, robust and cluster variances
* and their small-sample factors; weights; and the data problems (duplicate
* unit-time pairs, gaps, singleton units, a negative unit variance, a
* negative Hausman statistic, time-invariant covariates under fixed effects,
* a unit whose covariates never change, clusters that do not nest units).
* Nothing it writes is a reference file. It writes only to the folder named
* by the environment variable P0_OUT, which must be set and lie outside the
* repository.
* Run in batch mode from the repository root (CLAUDE.md, Environment), after
* p0_r_data.R:
*   $env:P0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\p0_work"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\p0_stata_panel.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, p0_stata_panel.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Add-ons: none (xtreg with fe, re, be, mle and cre, hausman, xttest0,
* estat mundlak and regress are Stata's own).
*
* Reads   <P0_OUT>/p0_pb.dta, p0_pu.dta, p0_pneg.dta, p0_phaus.dta,
*         p0_pdup.dta, p0_pconst.dta (written by p0_r_data.R)
* Writes  <P0_OUT>/p0_stata_panel_run.log   this script's own log
*         <P0_OUT>/p0_stata_results.dta     long form: part, case, quantity,
*                                           term, value, strvalue
*
* Parts
*   a  every estimator, variance and test on the balanced panel (b_*) and
*      the unbalanced one (u_*)
*   b  data problems and edge cases
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local out : env P0_OUT
if "`out'" == "" {
    display as error "P0_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture log close _all
log using "`out'/p0_stata_panel_run.log", replace text name(p0)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
which xtreg
which xtreg_re
which xtreg_fe
which xtreg_cre
which xtreg_mundlak
which hausman
which xttest0

* ------------------------------------------------------------------ results
capture frame drop res
frame create res str8 part str40 case str24 quantity str80 term double value str244 strvalue

capture program drop rp
program define rp
    args part case quantity term value strvalue
    frame post res ("`part'") ("`case'") ("`quantity'") ("`term'") (`value') (`"`strvalue'"')
end

capture program drop rmat
program define rmat
    args part case quantity M
    local cn : colfullnames `M'
    local rn : rowfullnames `M'
    local r = rowsof(`M')
    local c = colsof(`M')
    forvalues i = 1/`r' {
        local ri : word `i' of `rn'
        forvalues j = 1/`c' {
            local cj : word `j' of `cn'
            local nm "`cj'"
            if `r' > 1 local nm "`ri'|`cj'"
            frame post res ("`part'") ("`case'") ("`quantity'") ("`nm'") (`M'[`i', `j']) ("")
        }
    }
end

capture program drop rfit
program define rfit
    args part case
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    rmat `part' `case' b `b'
    rmat `part' `case' V `V'
    foreach s in N N_g N_clust df_m df_r df_a df_b F F_f p_f chi2 p r2 r2_a r2_w r2_b r2_o rss mss rmse sigma sigma_u sigma_e rho Tbar Tcon g_min g_avg g_max theta thta_min thta_5 thta_50 thta_95 thta_max corr chi2_mundlak df_mundlak p_mundlak ll ll_0 ll_c chi2_c rank converged ic {
        capture rp `part' `case' `s' "" e(`s')
    }
    foreach s in cmd model vce vcetype clustvar wtype sa depvar chi2type typ {
        rp `part' `case' `s' "" . "`e(`s')'"
    }
    capture confirm matrix e(theta)
    if !_rc {
        tempname th
        matrix `th' = e(theta)
        rmat `part' `case' theta_m `th'
    }
end

capture program drop emsgs
program define emsgs
    args part case file rc
    local k = 0
    local last ""
    tempname fh
    file open `fh' using "`file'", read text
    file read `fh' line
    local eof = r(eof)
    while `eof' == 0 {
        local t `"`macval(line)'"'
        file read `fh' line
        local eof = r(eof)
        while `eof' == 0 & substr(`"`macval(line)'"', 1, 2) == "> " {
            local more = substr(`"`macval(line)'"', 3, .)
            local t `"`macval(t)'`macval(more)'"'
            file read `fh' line
            local eof = r(eof)
        }
        local t = strtrim(subinstr(`"`macval(t)'"', `"""', "'", .))
        if `"`macval(t)'"' != "" local last `"`macval(t)'"'
        if ustrregexm(`"`macval(t)'"', "([Ww]arning|[Nn]ote:|omitted|collinear|not nested|repeated time|chi2 < 0|positive definite|rank of|singleton|gaps|not allowed|invalid|must be|does not vary|negative|r\([0-9]+\);|not found|unrecognized|no observations|insufficient|constant within|unbalanced|balanced|delta|panel variable|time variable)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            rp `part' `case' msg line`k' . `"`macval(t)'"'
            display as text `"  message: `macval(t)'"'
        }
    }
    file close `fh'
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        rp `part' `case' last_line "" . `"`macval(last)'"'
    }
end

* Run a command under capture noisily with its output in a temporary log,
* then record the return code, the messages, r() after a postestimation
* command, and the fit after an estimation command.
capture program drop efit
program define efit
    gettoken part 0 : 0
    gettoken case 0 : 0
    display as text _n "==== `part' `case': `0'"
    tempfile mf
    gettoken w1 : 0
    local post = inlist("`w1'", "estat", "hausman", "xttest0", "test", "xtset", "xtdescribe")
    if !`post' ereturn clear
    quietly log off p0
    quietly log using "`mf'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    tempname RT
    capture matrix `RT' = r(table)
    local hasRT = !_rc & !`post'
    if `post' {
        foreach s in chi2 p df F df_r rank lm chi2_mundlak df_mundlak p_mundlak N_clust imin imax tmin tmax tdelta gaps {
            local r`s' = r(`s')
        }
        foreach s in balanced {
            local s`s' "`r(`s')'"
        }
        foreach s in chi2 p df F df_r rank lm chi2_mundlak df_mundlak p_mundlak N_clust imin imax tmin tmax tdelta gaps {
            capture frame post res ("`part'") ("`case'") ("r_`s'") ("") (`r`s'') ("")
        }
        capture frame post res ("`part'") ("`case'") ("r_balanced") ("") (.) ("`sbalanced'")
    }
    quietly log close msgs
    quietly log on p0
    rp `part' `case' rc "" `rc'
    display as text "  return code `rc'"
    emsgs `part' `case' "`mf'.log" `rc'
    erase "`mf'.log"
    if `post' exit
    capture confirm matrix e(b)
    if _rc exit
    if "`e(cmd)'" == "" exit
    rfit `part' `case'
    if `hasRT' rmat `part' `case' table `RT'
    display as text "  N " e(N) ", N_g " e(N_g) ", sigma_u " e(sigma_u) ", sigma_e " e(sigma_e)
end

* ------------------------------------------------------------------ part a
foreach D in b u {
    use "`out'/p0_p`D'.dta", clear
    efit a `D'_xtset xtset id year
    xtset id year

    * pooled OLS
    efit a `D'_pool_conv regress y x1 x2 z i.f
    efit a `D'_pool_rob regress y x1 x2 z i.f, vce(robust)
    efit a `D'_pool_cl regress y x1 x2 z i.f, vce(cluster id)

    * fixed effects, one-way
    efit a `D'_fe_conv xtreg y x1 x2 i.f, fe
    efit a `D'_fe_cl xtreg y x1 x2 i.f, fe vce(cluster id)
    efit a `D'_fe_rob xtreg y x1 x2 i.f, fe vce(robust)
    efit a `D'_fe_clreg xtreg y x1 x2 i.f, fe vce(cluster region)
    efit a `D'_fe_z xtreg y x1 x2 z i.f, fe
    efit a `D'_fe_sector xtreg y x1 x2 i.f i.sector, fe
    * fixed effects, two-way (time dummies)
    efit a `D'_fe2_conv xtreg y x1 x2 i.f i.year, fe
    efit a `D'_fe2_cl xtreg y x1 x2 i.f i.year, fe vce(cluster id)

    * random effects
    efit a `D'_re_conv xtreg y x1 x2 z i.f, re
    efit a `D'_xttest0 xttest0
    efit a `D'_mund_re estat mundlak
    efit a `D'_re_cl xtreg y x1 x2 z i.f, re vce(cluster id)
    efit a `D'_mund_recl estat mundlak
    efit a `D'_re_rob xtreg y x1 x2 z i.f, re vce(robust)
    efit a `D'_re_sa xtreg y x1 x2 z i.f, re sa
    efit a `D'_xttest0_sa xttest0
    efit a `D'_re_sa_cl xtreg y x1 x2 z i.f, re sa vce(cluster id)
    efit a `D'_re2_conv xtreg y x1 x2 z i.f i.year, re
    efit a `D'_re2_cl xtreg y x1 x2 z i.f i.year, re vce(cluster id)
    efit a `D'_re_mle xtreg y x1 x2 z i.f, mle
    efit a `D'_re_mle_cl xtreg y x1 x2 z i.f, mle vce(cluster id)

    * between
    efit a `D'_be xtreg y x1 x2 z i.f, be
    efit a `D'_be_wls xtreg y x1 x2 z i.f, be wls
    efit a `D'_be_rob xtreg y x1 x2 z i.f, be vce(robust)

    * first differences
    efit a `D'_fd_conv regress D.y D.x1 D.x2 D.f2 D.f3
    efit a `D'_fd_cl regress D.y D.x1 D.x2 D.f2 D.f3, vce(cluster id)
    efit a `D'_fd2_cl regress D.y D.x1 D.x2 D.f2 D.f3 i.year, vce(cluster id)
    efit a `D'_fd_fv regress D.(y x1 x2) D.i.f, vce(cluster id)

    * correlated random effects
    efit a `D'_cre_conv xtreg y x1 x2 z i.f, cre
    efit a `D'_mund_cre estat mundlak
    efit a `D'_cre_cl xtreg y x1 x2 z i.f, cre vce(cluster id)
    efit a `D'_mund_crecl estat mundlak
    efit a `D'_cre_sa xtreg y x1 x2 z i.f, cre sa
    efit a `D'_cre_sa_cl xtreg y x1 x2 z i.f, cre sa vce(cluster id)
    efit a `D'_cre2_conv xtreg y x1 x2 z i.f i.year, cre
    efit a `D'_cre2_cl xtreg y x1 x2 z i.f i.year, cre vce(cluster id)
    efit a `D'_cre_sector xtreg y x1 x2 i.f i.sector, cre

    * estat mundlak after fe
    quietly xtreg y x1 x2 i.f, fe
    efit a `D'_mund_fe estat mundlak
    quietly xtreg y x1 x2 i.f, fe vce(cluster id)
    efit a `D'_mund_fecl estat mundlak
    quietly xtreg y x1 x2 z i.f, re sa
    efit a `D'_mund_resa estat mundlak

    * Hausman
    quietly xtreg y x1 x2 i.f, fe
    estimates store fe
    quietly xtreg y x1 x2 z i.f, re
    estimates store re
    efit a `D'_haus hausman fe re
    efit a `D'_haus_more hausman fe re, sigmamore
    efit a `D'_haus_less hausman fe re, sigmaless
    quietly xtreg y x1 x2 z i.f, re sa
    estimates store resa
    efit a `D'_haus_sa hausman fe resa
    quietly xtreg y x1 x2 i.f i.year, fe
    estimates store fe2
    quietly xtreg y x1 x2 z i.f i.year, re
    estimates store re2
    efit a `D'_haus2 hausman fe2 re2
    efit a `D'_haus2_more hausman fe2 re2, sigmamore
    quietly xtreg y x1 x2 i.f, fe vce(cluster id)
    estimates store fecl
    quietly xtreg y x1 x2 z i.f, re vce(cluster id)
    estimates store recl
    efit a `D'_haus_cl hausman fecl recl
    efit a `D'_haus_cl_force hausman fecl recl, force

    * weights
    efit a `D'_fe_pw xtreg y x1 x2 i.f [pw=w], fe
    efit a `D'_mund_fepw estat mundlak
    efit a `D'_fe_pwv xtreg y x1 x2 i.f [pw=wv], fe
    efit a `D'_fe_aw xtreg y x1 x2 i.f [aw=w], fe
    efit a `D'_fe_fw xtreg y x1 x2 i.f [fw=f], fe
    efit a `D'_re_pw xtreg y x1 x2 z i.f [pw=w], re
    efit a `D'_be_pw xtreg y x1 x2 z i.f [pw=w], be
    efit a `D'_cre_pw xtreg y x1 x2 z i.f [pw=w], cre
    efit a `D'_pool_pw regress y x1 x2 z i.f [pw=w], vce(cluster id)
    efit a `D'_fd_pw regress D.y D.x1 D.x2 D.f2 D.f3 [pw=w], vce(cluster id)

    * clusters that do not nest the units
    generate int cl2 = mod(id + year, 7)
    efit a `D'_fe_clnn xtreg y x1 x2 i.f, fe vce(cluster cl2)
    efit a `D'_re_clnn xtreg y x1 x2 z i.f, re vce(cluster cl2)
    efit a `D'_fe_clnn_nonest xtreg y x1 x2 i.f, fe vce(cluster cl2) nonest
    efit a `D'_re_clnn_nonest xtreg y x1 x2 z i.f, re vce(cluster cl2) nonest
}

* ------------------------------------------------------------------ part b
* duplicate unit-time pairs
use "`out'/p0_pdup.dta", clear
efit b dup_xtset xtset id year
efit b dup_xtset_id xtset id
efit b dup_fe xtreg y x1 x2 i.f, fe
efit b dup_re xtreg y x1 x2 z i.f, re
efit b dup_fd regress D.y D.x1 D.x2

* a negative unit variance estimate
use "`out'/p0_pneg.dta", clear
xtset id year
efit b neg_fe xtreg y x1 x2, fe
estimates store fe
efit b neg_re xtreg y x1 x2, re
estimates store re
efit b neg_xttest0 xttest0
efit b neg_haus hausman fe re
efit b neg_pool regress y x1 x2
efit b neg_be xtreg y x1 x2, be
efit b neg_re_sa xtreg y x1 x2, re sa
efit b neg_mle xtreg y x1 x2, mle
efit b neg_cre xtreg y x1 x2, cre
efit b neg_mund estat mundlak

* a negative Hausman statistic
use "`out'/p0_phaus.dta", clear
xtset id year
efit b hneg_fe xtreg y x1 x2, fe
estimates store fe
efit b hneg_re xtreg y x1 x2, re
estimates store re
efit b hneg_haus hausman fe re
efit b hneg_haus_more hausman fe re, sigmamore
efit b hneg_haus_less hausman fe re, sigmaless
efit b hneg_cre xtreg y x1 x2, cre
efit b hneg_mund estat mundlak
efit b hneg_cre_cl xtreg y x1 x2, cre vce(cluster id)

* a unit whose covariates never change
use "`out'/p0_pconst.dta", clear
xtset id year
efit b const_fe xtreg y x1 x2 i.f, fe
efit b const_re xtreg y x1 x2 z i.f, re
efit b const_cre xtreg y x1 x2 z i.f, cre
efit b const_fd regress D.y D.x1 D.x2 D.f2 D.f3, vce(cluster id)

* a time variable spaced by 2: D. needs delta(2)
use "`out'/p0_pb.dta", clear
replace year = 2001 + 2 * (year - 2001)
efit b delta2_xtset xtset id year
xtset id year
efit b delta2_fd regress D.y D.x1 D.x2 D.f2 D.f3
efit b delta2_xtset2 xtset id year, delta(2)
xtset id year, delta(2)
efit b delta2_fd2 regress D.y D.x1 D.x2 D.f2 D.f3

* only the time-invariant covariate, under fe; and one unit
use "`out'/p0_pb.dta", clear
xtset id year
efit b tinv_fe xtreg y z, fe
efit b tinv_cre xtreg y z, cre
efit b one_fe xtreg y x1 x2 if id == 1, fe
efit b one_re xtreg y x1 x2 if id == 1, re
efit b two_re xtreg y x1 x2 if id <= 2, re
efit b none_cre xtreg y, cre
* a variable with no within variation in a few units only
generate x3 = x1
replace x3 = 0 if id <= 3
efit b part_fe xtreg y x3 x2, fe

* ------------------------------------------------------------------ save
frame res {
    compress
    save "`out'/p0_stata_results.dta", replace
    display "results: " _N " rows"
}
log close p0
