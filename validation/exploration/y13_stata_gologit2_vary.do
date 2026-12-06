* y13_stata_gologit2_vary.do
*
* Exploratory, for phase Y0 of version 1.3.0 (Part 3, B1 to B3). Nothing it
* writes is a reference file. It writes only to the folder named by the
* environment variable Y13_OUT, which must be set and lie outside the
* repository.
*
* Questions:
*   B1  Does gologit2 3.2.8 accept products that vary (npl()) while their
*       components are constrained, the reverse, all varying, a varying
*       factor-by-covariate product and a varying square? How are the
*       coefficients laid out in e(b)?
*   B2  After each fit, does margins, dydx(x1 x2) predict(outcome(#))
*       differentiate correctly through products and squares that vary?
*       Checked against a central finite difference of predict, outcome(#)
*       computed in this do-file. This is the feasibility test of item 2.
*   B3  How often are predicted probabilities negative with varying products,
*       on sim_ordinal and on two harsher designs (sim_terms_ordinal with a
*       varying product and square; a 300-row subsample of sim_ordinal with
*       everything varying), and what does gologit2 report?
*   Also e(b), e(V) and the margins of G1 and G3 for y13_r_gologit_prototype.R
*   (B4).
*
* gologit2 3.2.8 from the ado folder of validation/stata_ado_lib.do, checked
* against its recorded SHA-256 by rm_check_ado. gologit2 maximizes with
* numerical derivatives (ORDINAL_SPEC.md: coefficients up to 1.6e-7 from the
* maximum), so it is run with tolerance(1e-10) ltolerance(1e-12) where it
* accepts them, and the comparisons here are of margins against finite
* differences at the same estimates, which that imprecision does not affect.
*
* Run in batch from the repository root (CLAUDE.md, Environment), with Y13_OUT
* set in the same command. The batch log, y13_stata_gologit2_vary.log in the
* repository root, is scanned for the serial number and deleted.
*
* Writes  <Y13_OUT>/y13_gol_run.log  this script's own log
*         <Y13_OUT>/y13_gol_mat.csv  case,matrix,row,col,value
*         <Y13_OUT>/y13_gol_fd.csv   case,outcome,var,margins,fd,se
*         <Y13_OUT>/y13_gol_fit.csv  case,rc,N,ll,nneg,minp,ncol
version 19
clear all
set more off
local out : env Y13_OUT
if `"`out'"' == "" {
    display as error "Set Y13_OUT to a folder outside the repository."
    exit 198
}
local out = subinstr(`"`out'"', "\", "/", .)
capture log close _all
log using "`out'/y13_gol_run.log", replace text name(own)

include "validation/stata_ado_lib.do"
rm_check_ado gologit2 `sha_gologit2' `adodir'
which gologit2

tempname fm ff fc
file open `fm' using "`out'/y13_gol_mat.csv", write text replace
file write `fm' "case,matrix,row,col,value" _n
file open `ff' using "`out'/y13_gol_fd.csv", write text replace
file write `ff' "case,outcome,var,margins,fd,se" _n
file open `fc' using "`out'/y13_gol_fit.csv", write text replace
file write `fc' "case,rc,N,ll,nneg,minp,ncol" _n

capture program drop savemat
program define savemat
    args M case fh
    local r = rowsof(`M')
    local c = colsof(`M')
    local rn : rowfullnames `M'
    local cn : colfullnames `M'
    forvalues i = 1/`r' {
        local a : word `i' of `rn'
        forvalues j = 1/`c' {
            local b : word `j' of `cn'
            file write `fh' "`case',`M',`a',`b'," %24.17g (`M'[`i',`j']) _n
        }
    }
end

capture program drop fdiff
program define fdiff, rclass
    args v j
    local h = 1e-5
    preserve
    quietly replace `v' = `v' + `h'
    quietly predict double pp if e(sample), pr outcome(#`j')
    quietly replace `v' = `v' - 2 * `h'
    quietly predict double pm if e(sample), pr outcome(#`j')
    quietly generate double d = (pp - pm) / (2 * `h')
    quietly summarize d, meanonly
    return scalar fd = r(mean)
    restore
end

* After a fit: the negative fitted probabilities (rows with any p_j < 0)
capture program drop negcount
program define negcount, rclass
    local J = e(k_cat)
    forvalues j = 1/`J' {
        quietly predict double q`j' if e(sample), pr outcome(#`j')
    }
    tempvar mn
    quietly egen double `mn' = rowmin(q1-q`J')
    quietly count if `mn' < 0 & e(sample)
    return scalar nneg = r(N)
    quietly summarize `mn' if e(sample), meanonly
    return scalar minp = r(min)
    drop q1-q`J'
end

local tol "tolerance(1e-10) ltolerance(1e-12)"

* ---------------- sim_ordinal: B1, B2, B3 ----------------
use "validation/data/sim_ordinal.dta", clear
capture confirm numeric variable f1
if _rc {
    encode f1, generate(f1n)
    drop f1
    rename f1n f1
}
local m_G1 "y_ord c.x1##c.x2 i.f1, npl(c.x1#c.x2)"
local m_G2 "y_ord c.x1##c.x2 i.f1, npl(x1 x2)"
local m_G3 "y_ord c.x1##c.x2 i.f1, npl(x1 x2 c.x1#c.x2)"
local m_G4 "y_ord x1 x2 i.f1 i.f1#c.x2, npl(i.f1#c.x2)"
local m_G4b "y_ord x1 x2 i.f1 2.f1#c.x2 3.f1#c.x2, npl(2.f1#c.x2 3.f1#c.x2)"
local m_G5 "y_ord c.x1##c.x1 x2 i.f1, npl(c.x1#c.x1)"
foreach k in G1 G2 G3 G4 G4b G5 {
    display as text _n "==== `k': gologit2 `m_`k''"
    capture noisily gologit2 `m_`k'' `tol' nolog
    local rc = _rc
    if `rc' == 198 {
        display as text "(retrying `k' without the tolerance options)"
        capture noisily gologit2 `m_`k'' nolog
        local rc = _rc
    }
    if `rc' {
        file write `fc' "`k',`rc',,,,," _n
        continue
    }
    negcount
    file write `fc' "`k',0,`e(N)'," %24.17g (e(ll)) ",`r(nneg)'," %24.17g (r(minp)) "," (colsof(e(b))) _n
    matrix b = e(b)
    savemat b `k' `fm'
    if inlist("`k'", "G1", "G3") {
        matrix V = e(V)
        savemat V `k' `fm'
    }
    local J = e(k_cat)
    forvalues j = 1/`J' {
        capture noisily margins, dydx(x1 x2) predict(pr outcome(#`j'))
        if _rc {
            file write `ff' "`k',`j',all,rc=`=_rc',," _n
            continue
        }
        matrix m`j' = r(b)
        matrix mV`j' = r(V)
        if inlist("`k'", "G1", "G3") {
            savemat m`j' `k' `fm'
            savemat mV`j' `k' `fm'
        }
        foreach v in x1 x2 {
            fdiff `v' `j'
            local fd = r(fd)
            local mg = m`j'[1, colnumb(m`j', "`v'")]
            local se = sqrt(mV`j'[colnumb(mV`j', "`v'"), colnumb(mV`j', "`v'")])
            file write `ff' "`k',`j',`v'," %24.17g (`mg') "," %24.17g (`fd') "," %24.17g (`se') _n
        }
    }
}

* ---------------- B3: harsher designs ----------------
* (i) a 300-row subsample of sim_ordinal, everything varying, with the product
set seed 20261127
generate double u = runiform()
sort u
keep in 1/300
display as text _n "==== H1: gologit2 y_ord c.x1##c.x2 i.f1, npl (300 rows)"
capture noisily gologit2 y_ord c.x1##c.x2 i.f1, npl `tol' nolog
if _rc == 0 {
    negcount
    file write `fc' "H1,0,`e(N)'," %24.17g (e(ll)) ",`r(nneg)'," %24.17g (r(minp)) "," (colsof(e(b))) _n
}
else file write `fc' "H1,`=_rc',,,,," _n

* (ii) sim_terms_ordinal: a varying product and a varying square
use "validation/data/sim_terms_ordinal.dta", clear
display as text _n "==== H2: gologit2 yord c.x1##c.x3 c.x2##c.x2, npl(c.x1#c.x3 c.x2#c.x2)"
capture noisily gologit2 yord c.x1##c.x3 c.x2##c.x2, npl(c.x1#c.x3 c.x2#c.x2) `tol' nolog
if _rc == 0 {
    negcount
    file write `fc' "H2,0,`e(N)'," %24.17g (e(ll)) ",`r(nneg)'," %24.17g (r(minp)) "," (colsof(e(b))) _n
}
else file write `fc' "H2,`=_rc',,,,," _n
display as text _n "==== H3: gologit2 yord c.x1##c.x3 c.x2##c.x2, npl"
capture noisily gologit2 yord c.x1##c.x3 c.x2##c.x2, npl `tol' nolog
if _rc == 0 {
    negcount
    file write `fc' "H3,0,`e(N)'," %24.17g (e(ll)) ",`r(nneg)'," %24.17g (r(minp)) "," (colsof(e(b))) _n
}
else file write `fc' "H3,`=_rc',,,,," _n

file close `fm'
file close `ff'
file close `fc'
log close own
