* 87_stata_ols_diag.do
*
* The Stata references for Linear Regression's diagnostics
* (DIAGNOSTICS_SPEC.md, Sections 3 and 5.5; pipeline 87): Breusch-Pagan
* (Koenker's n R^2, on the fitted values and on the regressors), White's
* test, the variance inflation factors, RESET, the skewness-kurtosis and
* Shapiro-Wilk tests, and the normal Q-Q points. It runs once: its file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\87_stata_ols_diag.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do (the long
* form and tp, tsave); validation/sw_n3_stata_lib.do (sw_n3, Shapiro-Wilk's
* exact p-value at n = 3).
*
* Reads   validation/data/sim_ols_pw.dta, sim_terms_ols.dta (committed);
*         <datadir>/sim_diag_ols.dta, sim_diag_ols_big.dta (script 87a),
*         <datadir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/data
* Writes  <refdir>/stata_diag_ols.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 87_stata_ols_diag.log, to validation/output, or to the same
*         folder when RAIDERMETRICS_REF_DIR is set
*
* Every design column is a named double variable built here (x1, x2, x1sq,
* x1x2, f1_2, f1_3, f1_2x2, f1_3x2, lninc, ihsw), so the columns' names are
* the R script's, and regress meets no factor-variable notation. Each spec's
* block reloads its data first (DIAGNOSTICS_SPEC.md Section 11.2).
* Specs (family linear, model ols):
*   bundled   y on x1 x2 f1_2 f1_3 (sim_ols_pw); cases classical, pw
*   terms     y on x1 x2 x1sq x1x2 f1_2 f1_3 f1_2x2 f1_3x2 lninc ihsw
*             (sim_terms_ols: a square, two products, a log and an IHS
*             covariate); case classical
*   logy      ln(ypos) on x1 x2 f1_2 f1_3 (sim_terms_ols); classical
*   ihsy      asinh(yihs) on x1 x2 f1_2 f1_3 (sim_terms_ols); classical
*   diag      y on x1 x2 f1_2 f1_3 (sim_diag_ols: heteroskedastic, skewed
*             errors); cases classical, pw
*   big       y on x1 x2 f1_2 f1_3 (sim_diag_ols_big, 6,000 rows): the
*             normality tests only (V1-B: Shapiro-Wilk above 5,000)
*   n3, n7, n8, n20  y on x1, the first n rows of sim_ols_pw: the
*             normality tests only (Shapiro-Wilk's and sktest's ranges)
* Blocks (unweighted cases; under pw only vif and reset, Q-L1):
*   bp_fit    estat hettest, iid: chi2, df, p
*   bp_rhs    estat hettest, rhs iid: chi2, df, p
*   white     White's test in double: e^2 on the columns, their squares and
*             pairwise products (regress drops the collinear ones); chi2 =
*             N R^2, df = e(df_m), p
*   vif       each column's VIF in double, 1/(1 - R^2) of the column on the
*             others (weighted as the fit, [aw = w] giving pweight's R^2), and
*             the mean (term "mean")
*   reset     RESET in double: y on the columns and the 2nd to 4th powers of
*             the standardized fitted values (weighted as the fit; under
*             [pw] the robust Wald F, as estat ovtest's refit gives it);
*             test of the powers: F, df, df_r, p
*   sk        sktest (Royston's adjustment): p_skew, p_kurt, chi2, p; sk_na
*             sktest, noadjust: chi2, p (only for n >= 8)
*   sw        Shapiro-Wilk W, z, p: swilk's r(W), r(z), r(p) for n >= 4;
*             at n = 3, swilk's r(W) with the exact p-value and z =
*             -invnormal(p) from sw_n3 (validation/sw_n3_stata_lib.do), where
*             swilk reports an approximation (DIAGNOSTICS_SPEC.md Section 3.5;
*             1.4.1, PATCH_1_4_1_SPEC.md Section 4 and QD-4 (a)); x_sw:
*             swilk's own W, z, p, reported, not judged
*   qq        the Q-Q points (bundled and diag, classical): the i-th smallest
*             residual (y) against mean + sd invnormal(i/(N+1)) (x), in double
*   x_white, x_vif, x_reset  estat imtest, white; estat vif; estat ovtest:
*             Stata's float-based values, reported beside the double ones,
*             not judged
*   beh_rc    the return codes of the commands Stata refuses (BP, White and
*             swilk under [pw]; BP after vce(robust) and vce(cluster)),
*             reported, not judged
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
capture confirm file "`refdir'/stata_diag_ols.dta"
if _rc == 0 {
    display as error "`refdir'/stata_diag_ols.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/87_stata_ols_diag.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
include validation/terms_stata_lib.do
include validation/sw_n3_stata_lib.do
global T_FAM linear
global T_MODEL ols

* the design columns of a data set with x1, x2, f1 (1 Low, 2 Mid, 3 High)
capture program drop dcols
program define dcols
    gen double f1_2 = (f1 == 2)
    gen double f1_3 = (f1 == 3)
end

* the return code of a command Stata may refuse, as behavior
capture program drop dbeh
program define dbeh
    gettoken name 0 : 0
    capture `0'
    tp beh_rc "" "`name'" "" rc _rc
end

* the residual-based tests of the current (unweighted) fit; cols the columns
capture program drop dres
program define dres
    args y cols
    tempvar e yh e2
    quietly predict double `e', residuals
    quietly predict double `yh', xb
    quietly estat hettest, iid
    tp bp_fit "" "" "" chi2 r(chi2)
    tp bp_fit "" "" "" df r(df)
    tp bp_fit "" "" "" p r(p)
    quietly estat hettest, rhs iid
    tp bp_rhs "" "" "" chi2 r(chi2)
    tp bp_rhs "" "" "" df r(df)
    tp bp_rhs "" "" "" p r(p)
    * White's test in double
    quietly gen double `e2' = `e'^2
    local prods ""
    local nc : word count `cols'
    forvalues i = 1/`nc' {
        forvalues j = 1/`i' {
            local a : word `i' of `cols'
            local b : word `j' of `cols'
            tempvar p`i'_`j'
            quietly gen double `p`i'_`j'' = `a' * `b'
            local prods "`prods' `p`i'_`j''"
        }
    }
    tempname hold
    _estimates hold `hold', restore
    quietly regress `e2' `cols' `prods'
    tp white "" "" "" chi2 `=e(N) * e(r2)'
    tp white "" "" "" df e(df_m)
    tp white "" "" "" p `=chi2tail(e(df_m), e(N) * e(r2))'
    _estimates unhold `hold'
    capture estat imtest, white
    if _rc == 0 {
        tp x_white "" "" "" chi2 r(chi2)
        tp x_white "" "" "" df r(df)
    }
    dnorm `e'
end

* the normality tests of a residual variable
capture program drop dnorm
program define dnorm
    args e
    quietly count if !missing(`e')
    local n = r(N)
    if `n' >= 8 {
        quietly sktest `e'
        tp sk "" "" "" p_skew r(p_skew)
        tp sk "" "" "" p_kurt r(p_kurt)
        tp sk "" "" "" chi2 r(chi2)
        tp sk "" "" "" p r(p_chi2)
        quietly sktest `e', noadjust
        tp sk_na "" "" "" chi2 r(chi2)
        tp sk_na "" "" "" p r(p_chi2)
    }
    * Shapiro-Wilk (block sw): swilk's W, z and p for n >= 4; at n = 3,
    * swilk's W with the exact p-value and its z from sw_n3. Block x_sw:
    * swilk's own W, z and p at every n, reported
    capture swilk `e'
    if _rc {
        tp beh_rc "" "swilk" "" rc _rc
    }
    else {
        tempname sW xz xp swz swp
        scalar `sW' = r(W)
        scalar `xz' = r(z)
        scalar `xp' = r(p)
        scalar `swz' = r(z)
        scalar `swp' = r(p)
        if `n' == 3 {
            sw_n3 `sW'
            scalar `swz' = r(z)
            scalar `swp' = r(p)
        }
        tp sw "" "" "" W `sW'
        tp sw "" "" "" z `swz'
        tp sw "" "" "" p `swp'
        tp x_sw "" "" "" W `sW'
        tp x_sw "" "" "" z `xz'
        tp x_sw "" "" "" p `xp'
    }
end

* VIF and RESET of the current fit (weighted as the fit when wt is set)
capture program drop dvifreset
program define dvifreset
    args y cols wt
    tempvar yh z z2 z3 z4
    quietly predict double `yh', xb
    local awt ""
    if "`wt'" != "" local awt "[aw = `wt']"
    local pwt ""
    if "`wt'" != "" local pwt "[pw = `wt']"
    tempname hold
    _estimates hold `hold', restore
    local nc : word count `cols'
    local tot 0
    forvalues j = 1/`nc' {
        local c : word `j' of `cols'
        local others : list cols - c
        quietly regress `c' `others' `awt'
        local v = 1 / (1 - e(r2))
        tp vif "" "`c'" "" vif `v'
        local tot = `tot' + `v'
    }
    tp vif "" "mean" "" vif `=`tot' / `nc''
    quietly summarize `yh'
    quietly gen double `z' = (`yh' - r(mean)) / r(sd)
    quietly gen double `z2' = `z'^2
    quietly gen double `z3' = `z'^3
    quietly gen double `z4' = `z'^4
    quietly regress `y' `cols' `z2' `z3' `z4' `pwt'
    quietly test `z2' `z3' `z4'
    tp reset "" "" "" F r(F)
    tp reset "" "" "" df r(df)
    tp reset "" "" "" df_r r(df_r)
    tp reset "" "" "" p r(p)
    _estimates unhold `hold'
    capture estat vif
    if _rc == 0 {
        local k = 1
        while "`r(name_`k')'" != "" {
            tp x_vif "" "`r(name_`k')'" "" vif r(vif_`k')
            local ++k
        }
    }
    capture estat ovtest
    if _rc == 0 tp x_reset "" "" "" F r(F)
end

* the Q-Q points of a residual variable, in double
capture program drop dqq
program define dqq
    args e
    preserve
    quietly keep if !missing(`e')
    sort `e'
    quietly summarize `e'
    local m = r(mean)
    local s = r(sd)
    local N = r(N)
    forvalues i = 1/`N' {
        tp qq "" "`i'" "" x `=`m' + `s' * invnormal(`i' / (`N' + 1))'
        tp qq "" "`i'" "" y `=`e'[`i']'
    }
    restore
end

* ---------------------------------------------------------------- bundled
global T_SPEC bundled
global T_CASE classical
use "validation/data/sim_ols_pw.dta", clear
dcols
regress y x1 x2 f1_2 f1_3
dres y "x1 x2 f1_2 f1_3"
dvifreset y "x1 x2 f1_2 f1_3" ""
tempvar e
predict double `e', residuals
dqq `e'
foreach v in robust "cluster cluster_id" {
    use "validation/data/sim_ols_pw.dta", clear
    dcols
    quietly regress y x1 x2 f1_2 f1_3, vce(`v')
    local c = word("`v'", 1)
    dbeh hettest_`c' estat hettest, iid
}
global T_CASE pw
use "validation/data/sim_ols_pw.dta", clear
dcols
regress y x1 x2 f1_2 f1_3 [pw = w]
dvifreset y "x1 x2 f1_2 f1_3" w
dbeh hettest_pw estat hettest, iid
dbeh imtest_pw estat imtest, white
tempvar e
predict double `e', residuals
dbeh swilk_pw swilk `e' [aw = w]

* ---------------------------------------------------------------- terms
global T_SPEC terms
global T_CASE classical
use "validation/data/sim_terms_ols.dta", clear
dcols
gen double x1sq = x1^2
gen double x1x2 = x1 * x2
gen double f1_2x2 = f1_2 * x2
gen double f1_3x2 = f1_3 * x2
gen double lninc = ln(income)
gen double ihsw = asinh(wealth)
local tc "x1 x2 x1sq x1x2 f1_2 f1_3 f1_2x2 f1_3x2 lninc ihsw"
regress y `tc'
dres y "`tc'"
dvifreset y "`tc'" ""

* ---------------------------------------------------------------- logy, ihsy
foreach s in logy ihsy {
    global T_SPEC `s'
    global T_CASE classical
    use "validation/data/sim_terms_ols.dta", clear
    dcols
    if "`s'" == "logy" gen double yt = ln(ypos)
    else gen double yt = asinh(yihs)
    regress yt x1 x2 f1_2 f1_3
    dres yt "x1 x2 f1_2 f1_3"
    dvifreset yt "x1 x2 f1_2 f1_3" ""
}

* ---------------------------------------------------------------- diag
global T_SPEC diag
global T_CASE classical
use "$D_DATADIR/sim_diag_ols.dta", clear
dcols
regress y x1 x2 f1_2 f1_3
dres y "x1 x2 f1_2 f1_3"
dvifreset y "x1 x2 f1_2 f1_3" ""
tempvar e
predict double `e', residuals
dqq `e'
global T_CASE pw
use "$D_DATADIR/sim_diag_ols.dta", clear
dcols
regress y x1 x2 f1_2 f1_3 [pw = w]
dvifreset y "x1 x2 f1_2 f1_3" w

* ---------------------------------------------------------------- big
global T_SPEC big
global T_CASE classical
use "$D_DATADIR/sim_diag_ols_big.dta", clear
dcols
regress y x1 x2 f1_2 f1_3
tempvar e
predict double `e', residuals
dnorm `e'

* ---------------------------------------------------------------- small n
foreach n in 3 7 8 20 {
    global T_SPEC n`n'
    global T_CASE classical
    use "validation/data/sim_ols_pw.dta", clear
    keep in 1/`n'
    regress y x1
    tempvar e
    predict double `e', residuals
    dnorm `e'
}

tsave "`refdir'/stata_diag_ols.dta"
log close ref
