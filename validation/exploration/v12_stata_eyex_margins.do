* v12_stata_eyex_margins.do
*
* Exploratory, for phase V1 of version 1.2.0: margins' own eyex(), dyex() and
* eydx() against the Mata engine of pipelines 92 and 93 (diag_stata_mata.do),
* on a covariate positive in every row and on covariates with values at or
* below 0. DIAGNOSTICS_SPEC.md Section 10.1, question Q-E1 (the owner's
* decision of 2026-11-22, which asked how margins treats x <= 0). Nothing it
* writes is a reference file. It writes only to the folder named by the
* environment variable V12_OUT (outside the repository).
* Run in batch mode from the repository root, as v12_stata_ols.do. The batch
* log is scanned and deleted as CONVENTIONS 7 says.
*
* Reads   validation/data/sim_terms_ols.dta (through diag_stata_fits.do's
*         dgload), and the libraries of pipelines 92 and 93
* Writes  <V12_OUT>/v12_stata_eyex_margins_run.log  this script's own log
*         <V12_OUT>/v12_stata_eyex_margins.dta      case, term, col, quantity,
*                                                   the engine's value, margins'
*                                                   value, their relative
*                                                   difference
*
* Models, each after regress on the terms data
*   A  93's model (interactions, square, log and IHS terms), x1 and x2 as they
*      are (both take values at or below 0)
*   B  the same, x1 shifted to be positive in every row
*   C  main effects, x1 and x2 as they are;  D  main effects, x1 shifted
*   E  x1 x2 c.x1#c.x2;  F  x1 x2 lninc c.lninc#c.x1;  G  x1 x2 c.x1#c.x1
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
log using "`out'/v12_stata_eyex_margins_run.log", replace text name(x)
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
frame T: recast str16 family
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do
include validation/diag_stata_mata.do
include validation/diag_stata_fits.do

capture program drop cbx
program define cbx
    args tag
    local it ""
    local nm ""
    foreach v in x1 x2 {
        foreach kd in eyex dyex eydx {
            local it "`it';el|`v'=`kd'|data|-"
            local nm "`nm' `v'|`kd'"
        }
    }
    global T_CASE `tag'
    dgm_block el_avg "" 1 . . "`it'" "`nm'"
    foreach kd in eyex dyex eydx {
        quietly margins, `kd'(x1 x2)
        matrix MB = r(b)
        matrix MV = r(V)
        forvalues j = 1/2 {
            local v : word `j' of x1 x2
            tp x_el_avg "" "`v'" "`kd'" b MB[1,`j']
            tp x_el_avg "" "`v'" "`kd'" se sqrt(MV[`j',`j'])
        }
    }
end

global T_SPEC dg
global T_FAM linear
global T_MODEL ols
global DG_WVAR ""
global DG_A "."
global DG_B "."
* A: 93's model, x1 and x2 as they are (both take values at or below 0)
dgload ols
summarize x1 x2 income wealth
quietly regress y $DG_TERMS
dgcall "cbx A_full" lin "" ""
* B: 93's model with x1 shifted to be positive in every row (x2 unchanged)
dgload ols
quietly summarize x1
quietly replace x1 = x1 - r(min) + 1
summarize x1 x2
quietly regress y $DG_TERMS
dgcall "cbx B_full_x1pos" lin "" ""
* C: main effects only, x1 and x2 as they are (Q-E1's kind of model)
dgload ols
quietly regress y x1 x2 i.f1 i.f2 lninc ihsw
dgcall "cbx C_main" lin "" ""
* D: main effects, x1 shifted positive
dgload ols
quietly summarize x1
quietly replace x1 = x1 - r(min) + 1
quietly regress y x1 x2 i.f1 i.f2 lninc ihsw
dgcall "cbx D_main_x1pos" lin "" ""
* E: one interaction only, c.x1#c.x2, x1 and x2 as they are
dgload ols
quietly regress y x1 x2 c.x1#c.x2
dgcall "cbx E_x1x2" lin "" ""
* F: one interaction, c.lninc#c.x1 (a generated variable in it)
dgload ols
quietly regress y x1 x2 lninc c.lninc#c.x1
dgcall "cbx F_lnincx1" lin "" ""
* G: a square, c.x1#c.x1
dgload ols
quietly regress y x1 x2 c.x1#c.x1
dgcall "cbx G_x1sq" lin "" ""
frame T {
    keep if quantity == "b" | quantity == "se"
    keep case block term col quantity value
    reshape wide value, i(case term col quantity) j(block) string
    generate double rel = abs(valuex_el_avg - valueel_avg) / abs(valueel_avg)
    format value* %14.0g
    format rel %9.2e
    list case term col quantity valueel_avg valuex_el_avg rel, sepby(case) noobs
    save "`out'/v12_stata_eyex_margins.dta", replace
}
log close x
