* x11_stata_behavior.do
*
* Exploratory, for phase X1 of version 1.1.0: the Stata behaviors that
* INTERACTIONS_SPEC.md relies on (Section 9.3; the X1 prompt's Part 1, items
* 2 to 7). Nothing it writes is a reference file. It writes only to the
* folder named by the environment variable X11_OUT, which must be set and lie
* outside the repository. x11_r_behavior.R reads its results and judges each
* item against the specification.
* Run in batch mode from the repository root (CLAUDE.md, Environment), after
* x11_r_data.R:
*   $env:X11_OUT = "%USERPROFILE%\Desktop\jamovi_dev\x1_work\part1"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\x11_stata_behavior.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, x11_stata_behavior.log in the repository root, is scanned
* and deleted as CONVENTIONS 7 says.
*
* Add-ons: SPost13's brant and gologit2 3.2.8, from the ado folder of
* validation/stata_ado_lib.do, each checked against its recorded SHA-256
* (brant.ado as do-files 19 to 22 check it; gologit2.ado by rm_check_ado).
*
* Reads   <X11_OUT>/x11_cs.dta, x11_panel.dta (x11_r_data.R)
* Writes  <X11_OUT>/x11_stata_behavior_run.log  this script's own log
*         <X11_OUT>/x11_stata_results.dta       long form: section, case,
*                                               term, col, quantity, value,
*                                               strvalue
*
* Sections
*   atm  item 2: margins, dydx(*) atmeans after logit with c.x1#c.x2,
*        i.f1#c.x2 and i.f1#i.f2 (unweighted and [pweight = w]): r(at),
*        r(table), e(b) and e(V), so that R can tell the product of the means
*        from the mean of the product; and the MEM of a transformed covariate
*        by a hand-set at() combined with (mean) _all
*   brant item 3: SPost13's brant after ologit with a covariate product, a
*        factor, a factor x covariate and a factor x factor product; and the
*        J - 1 binary logits fitted as brant fits them (logit at its default
*        tolerance), whose estimates R uses to tell convergence error from
*        a difference in the formula
*   gol  item 4: gologit2 3.2.8 with a product in its main list, pl(),
*        npl(), pl, npl and autofit
*   bw   item 5: summarize [aw = w] (the weighted SD of Section 3.6), and
*        the Bellemare-Wichman elasticities of Section 3.11 by nlcom
*   lab  item 6: the names, order and value labels of i.f1#i.f2, i.f2#i.f1
*        and i.f1#c.x2
*   fe   item 7: margins after xtreg, fe: the default prediction, dydx(*),
*        dydx(*) atmeans and margins fac, each also with predict(xb);
*        whether margins accepts predict(xbu) or predict(u); dydx(x1)
*        at(z = ...) with and without noestimcheck; dydx(z) for a
*        time-invariant z
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local out : env X11_OUT
if "`out'" == "" {
    display as error "X11_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture log close _all
log using "`out'/x11_stata_behavior_run.log", replace text name(x11)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

include validation/stata_ado_lib.do
display as text "ado folder: `adodir'"
rm_check_ado gologit2 `sha_gologit2' `adodir'
* brant.ado: the path and SHA-256 check of do-files 19 to 22
local brant_sha256 "85c707ca157e57cb95429c0df4b84945805884327c4de6e5250b9c492b37733f"
rm_check_ado brant `brant_sha256' `adodir'
which brant
which gologit2

capture frame drop R
frame create R str8 section str24 case str60 term str60 col str24 quantity double value str244 strvalue
capture program drop xp
program define xp
    args section case term col quantity value strvalue
    frame post R ("`section'") ("`case'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end
* every element of a matrix, with its row and column names (equation:name)
capture program drop xpm
program define xpm
    args section case M quantity
    local rn : rowfullnames `M'
    local cn : colfullnames `M'
    forvalues i = 1/`=rowsof(`M')' {
        forvalues j = 1/`=colsof(`M')' {
            local a : word `i' of `rn'
            local b : word `j' of `cn'
            xp `section' `case' "`a'" "`b'" "`quantity'" `M'[`i',`j']
        }
    }
end
* the b, se and p rows of r(table) (the matrix T)
capture program drop xpt
program define xpt
    args section case T
    local cn : colfullnames `T'
    foreach q in b se pvalue {
        local i = rownumb(`T', "`q'")
        forvalues j = 1/`=colsof(`T')' {
            local b : word `j' of `cn'
            xp `section' `case' "`b'" "" `q' `T'[`i',`j']
        }
    }
end

* ============================================================== atm (item 2)
use "`out'/x11_cs.dta", clear
generate double lninc = ln(income)
generate double ihsw = asinh(wealth)
foreach wc in unw pw {
    local wexp ""
    if "`wc'" == "pw" local wexp "[pweight = w]"
    display as text _n "==== atm `wc': logit with c.x1#c.x2 i.f1#c.x2 i.f1#i.f2"
    logit ybin x1 x2 i.f1 i.f2 c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 `wexp', nolog
    tempname B V T AT
    matrix `B' = e(b)
    matrix `V' = e(V)
    xpm atm `wc'_prod `B' b
    xpm atm `wc'_prod `V' V
    margins, dydx(*) atmeans
    matrix `T' = r(table)
    matrix `AT' = r(at)
    xpm atm `wc'_prod `AT' at
    xpt atm `wc'_prod `T'
    * the same evaluation point written as at((mean) _all)
    margins, dydx(*) at((mean) _all)
    matrix `T' = r(table)
    matrix `AT' = r(at)
    xpm atm `wc'_prodall `AT' at
    xpt atm `wc'_prodall `T'

    display as text _n "==== atm `wc': transformed covariates, hand-set at()"
    logit ybin lninc ihsw x2 c.lninc#c.x2 i.f1 `wexp', nolog
    matrix `B' = e(b)
    matrix `V' = e(V)
    xpm atm `wc'_tr `B' b
    xpm atm `wc'_tr `V' V
    local wsum ""
    if "`wc'" == "pw" local wsum "[aweight = w]"
    quietly summarize income if e(sample) `wsum'
    local minc = r(mean)
    quietly summarize wealth if e(sample) `wsum'
    local mwea = r(mean)
    xp atm `wc'_tr "income" "" mean `minc'
    xp atm `wc'_tr "wealth" "" mean `mwea'
    local at1 = ln(`minc')
    local at2 = asinh(`mwea')
    capture noisily margins, dydx(lninc ihsw x2) at((mean) _all lninc = `at1' ihsw = `at2')
    xp atm `wc'_tr "" "" rc_handset _rc
    if _rc == 0 {
        matrix `T' = r(table)
        matrix `AT' = r(at)
        xpm atm `wc'_trhand `AT' at
        xpt atm `wc'_trhand `T'
    }
    margins, dydx(lninc ihsw x2) atmeans
    matrix `T' = r(table)
    matrix `AT' = r(at)
    xpm atm `wc'_trmeans `AT' at
    xpt atm `wc'_trmeans `T'
}

* ============================================================ brant (item 3)
local bcases `" "cc|x1 x2 c.x1#c.x2" "fac|x1 x2 i.f1" "fc|x1 x2 i.f1 i.f1#c.x2" "ff|x1 i.f1 i.f2 i.f1#i.f2" "'
foreach bc of local bcases {
    gettoken nm rhs : bc, parse("|")
    local rhs = substr("`rhs'", 2, .)
    display as text _n "==== brant `nm': ologit yord `rhs'"
    ologit yord `rhs', nolog
    tempname B V
    matrix `B' = e(b)
    matrix `V' = e(V)
    xpm brant `nm' `B' b
    capture noisily brant, detail
    local rc = _rc
    xp brant `nm' "" "" rc `rc'
    if `rc' == 0 {
        xp brant `nm' "_all" "" chi2 r(chi2)
        xp brant `nm' "_all" "" df r(df)
        xp brant `nm' "_all" "" p r(p)
        tempname IV
        matrix `IV' = r(ivtests)
        xpm brant `nm' `IV' ivtests
    }
    * the binary logits as brant fits them (logit at Stata's default
    * tolerance), so that R can recompute the test from the same estimates
    forvalues j = 1/3 {
        capture drop ygt
        quietly generate ygt = yord > `j' if !missing(yord)
        quietly logit ygt `rhs'
        tempname BL
        matrix `BL' = e(b)
        xpm brant `nm'_lg`j' `BL' b
    }
}

* ============================================================== gol (item 4)
local gcases `" "main|" "pl_prod|pl(c.x1#c.x2)" "npl_prod|npl(c.x1#c.x2)" "pl_x1|pl(x1)" "npl_x1|npl(x1)" "pl|pl" "npl|npl" "autofit|autofit" "'
foreach gc of local gcases {
    gettoken nm opt : gc, parse("|")
    local opt = substr("`opt'", 2, .)
    display as text _n "==== gologit2 `nm': yord x1 x2 c.x1#c.x2 i.f1, `opt'"
    capture noisily gologit2 yord x1 x2 c.x1#c.x2 i.f1, `opt' nolog
    local rc = _rc
    xp gol `nm' "" "" rc `rc'
    if `rc' == 0 {
        xp gol `nm' "" "" plvars . "`e(plvars)'"
        xp gol `nm' "" "" nplvars . "`e(nplvars)'"
        xp gol `nm' "" "" xvars . "`e(xvars)'"
        xp gol `nm' "" "" ll e(ll)
        xp gol `nm' "" "" k e(k)
        tempname B
        matrix `B' = e(b)
        xpm gol `nm' `B' b
    }
}

* =============================================================== bw (item 5)
* the weighted SD of Section 3.6: summarize [aw = w]
foreach v in x2 wealth {
    quietly summarize `v'
    xp bw sd `v' "" mean_unw r(mean)
    xp bw sd `v' "" sd_unw r(sd)
    xp bw sd `v' "" N r(N)
    quietly summarize `v' [aweight = w]
    xp bw sd `v' "" mean_aw r(mean)
    xp bw sd `v' "" sd_aw r(sd)
    xp bw sd `v' "" sum_w r(sum_w)
}
generate double ihsy = asinh(yihs)
foreach wc in unw pw {
    local wexp ""
    local wsum ""
    if "`wc'" == "pw" {
        local wexp "[pweight = w]"
        local wsum "[aweight = w]"
    }
    * main effects: x1 in levels, wealth as IHS, income as log, f1 a factor
    display as text _n "==== bw `wc' main effects"
    regress ihsy x1 ihsw lninc i.f1 `wexp'
    tempname B V
    matrix `B' = e(b)
    matrix `V' = e(V)
    xpm bw `wc'_main `B' b
    xpm bw `wc'_main `V' V
    foreach v in yihs x1 wealth income {
        quietly summarize `v' if e(sample) `wsum'
        local m_`v' = r(mean)
        xp bw `wc'_main "`v'" "" mean `m_`v''
    }
    local sy "(sqrt(`m_yihs'^2 + 1) / `m_yihs')"
    nlcom (el_x1: _b[x1] * `m_x1' * `sy') ///
          (el_ihsw: _b[ihsw] * `m_wealth' / sqrt(`m_wealth'^2 + 1) * `sy') ///
          (el_lninc: _b[lninc] * `sy') ///
          (pc_2f1: 100 * (sinh(asinh(`m_yihs') + _b[2.f1]) / `m_yihs' - 1)) ///
          (pc_3f1: 100 * (sinh(asinh(`m_yihs') + _b[3.f1]) / `m_yihs' - 1))
    tempname NB NV
    matrix `NB' = r(b)
    matrix `NV' = r(V)
    xpm bw `wc'_main `NB' nlcom_b
    xpm bw `wc'_main `NV' nlcom_V
    * with interactions: delta at the means includes the product terms
    display as text _n "==== bw `wc' with c.x1#c.x2 and i.f1#c.x2"
    regress ihsy x1 x2 ihsw lninc i.f1 c.x1#c.x2 i.f1#c.x2 `wexp'
    matrix `B' = e(b)
    matrix `V' = e(V)
    xpm bw `wc'_int `B' b
    xpm bw `wc'_int `V' V
    foreach v in yihs x1 x2 wealth {
        quietly summarize `v' if e(sample) `wsum'
        local m_`v' = r(mean)
        xp bw `wc'_int "`v'" "" mean `m_`v''
    }
    local sy "(sqrt(`m_yihs'^2 + 1) / `m_yihs')"
    nlcom (el_x1: (_b[x1] + _b[c.x1#c.x2] * `m_x2') * `m_x1' * `sy') ///
          (pc_2f1: 100 * (sinh(asinh(`m_yihs') + _b[2.f1] + _b[2.f1#c.x2] * `m_x2') / `m_yihs' - 1))
    matrix `NB' = r(b)
    matrix `NV' = r(V)
    xpm bw `wc'_int `NB' nlcom_b
    xpm bw `wc'_int `NV' nlcom_V
}

* ============================================================== lab (item 6)
foreach lc in "f1f2|i.f1#i.f2" "f2f1|i.f2#i.f1" "f1x2|i.f1#c.x2" "full|i.f1##i.f2" {
    gettoken nm term : lc, parse("|")
    local term = substr("`term'", 2, .)
    display as text _n "==== lab `nm': regress ycont `term'"
    regress ycont `term'
    local cn : colfullnames e(b)
    local j = 0
    foreach c of local cn {
        local ++j
        xp lab `nm' "`c'" "" position `j'
        * the value labels Stata shows for the levels in the name
        local shown ""
        local parts = subinstr("`c'", "#", " ", .)
        foreach p of local parts {
            if ustrregexm("`p'", "^([0-9]+)[a-z]*\.(f[12])$") {
                local lv = ustrregexs(1)
                local vn = ustrregexs(2)
                local vl : label (`vn') `lv'
                local shown "`shown'`vn'=`vl' "
            }
            else local shown "`shown'`p' "
        }
        xp lab `nm' "`c'" "" label . "`shown'"
    }
}

* =============================================================== fe (item 7)
use "`out'/x11_panel.dta", clear
xtset id t
display as text _n "==== fe: xtreg y c.x1##c.x2 c.x1##c.z i.fac, fe"
xtreg y c.x1##c.x2 c.x1##c.z i.fac, fe
tempname B V T AT
matrix `B' = e(b)
matrix `V' = e(V)
xpm fe fit `B' b
xpm fe fit `V' V
xp fe fit "" "" predict_default . "`e(predict)'"
quietly predict double u_hat, u
quietly summarize u_hat if e(sample)
xp fe fit "" "" mean_u r(mean)
quietly predict double xb_hat, xb
quietly summarize xb_hat if e(sample)
xp fe fit "" "" mean_xb r(mean)
quietly summarize y if e(sample)
xp fe fit "" "" mean_y r(mean)
foreach v in x1 x2 z {
    quietly summarize `v' if e(sample)
    xp fe fit "`v'" "" mean r(mean)
}
quietly tabulate fac if e(sample), matcell(`T')
forvalues l = 1/3 {
    xp fe fit "`l'.fac" "" share `T'[`l',1] / e(N)
}
* margins with the unit effects: predict(xbu) and predict(u)
foreach pr in xbu u {
    capture noisily margins, predict(`pr')
    xp fe `pr' "" "" rc _rc
    capture noisily margins, dydx(*) predict(`pr')
    xp fe `pr' "" "" rc_dydx _rc
}
* the conditional effect at values of the time-invariant z, without
* margins' estimability check (it reports "not estimable" with it, below)
margins, dydx(x1) at(z = (-1 0 1)) noestimcheck
matrix `T' = r(table)
xpt fe noest_cme `T'
foreach pr in default xb {
    local popt ""
    if "`pr'" != "default" local popt "predict(`pr')"
    margins, `popt'
    xp fe `pr' "" "" predict_label . "`r(predict1_label)'"
    xp fe `pr' "" "" expression . "`r(expression)'"
    matrix `T' = r(table)
    xpt fe `pr'_overall `T'
    margins, dydx(*) `popt'
    matrix `T' = r(table)
    xpt fe `pr'_ame `T'
    margins, dydx(*) atmeans `popt'
    matrix `T' = r(table)
    matrix `AT' = r(at)
    xpm fe `pr'_mem `AT' at
    xpt fe `pr'_mem `T'
    margins fac, `popt'
    matrix `T' = r(table)
    xpt fe `pr'_pm `T'
    margins, dydx(x1) at(z = (-1 0 1)) `popt'
    matrix `T' = r(table)
    xpt fe `pr'_cme `T'
}

frame R {
    compress
    save "`out'/x11_stata_results.dta", replace
    display as text "wrote `out'/x11_stata_results.dta: " _N " rows"
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close x11
