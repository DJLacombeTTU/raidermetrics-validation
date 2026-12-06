* 93_stata_elasticities.do
*
* The Stata references for the general elasticities (DIAGNOSTICS_SPEC.md,
* Sections 6 and 11.2; pipeline 93): eyex, dyex and eydx of every covariate,
* averaged over the rows and at the means, with their delta-method SEs, in
* every family, model and case of pipeline 85's Part A (diag_stata_fits.do),
* on the terms data with every term kind. It runs once: its file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\93_stata_elasticities.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do; shared
* programs: validation/terms_stata_lib.do, terms_stata_mata.do,
* terms_stata_mi.do (1.1.0's, unchanged), diag_stata_mata.do (the engine)
* and diag_stata_fits.do (the fits).
*
* Reads   validation/data/sim_terms_<family>.dta (script 74a, committed)
* Writes  <refdir>/stata_diag_elas.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 93_stata_elasticities.log, to validation/output, or to the
*         same folder when RAIDERMETRICS_REF_DIR is set
*
* Blocks, each scale (eq: "", or out1 .. out4, or the Tobit family's xb, pr,
* e, ystar), b and se, from the Mata engine (diag_stata_mata.do; Section
* 6.1's formulas, x on its own scale, so that income's and wealth's
* elasticities are in units of income and wealth through the chain rule):
*   el_avg     averaged over the rows (weighted with probability weights)
*   el_means   at the means (1.1.0's atmeans convention: the generated
*              covariates at the transformation of the mean)
* term the covariate (x1, x2, income, wealth), col the kind (eyex, dyex,
* eydx). Under first differences only dyex (no predicted levels, V0-E).
* Every value is computed, whatever the sign of the prediction (the module's
* domain rule, V1-E, blanks eyex and eydx where a prediction is at or below
* 0; Stata computes them).
* Cross-checks, reported by 93c and not judged: margins' own eyex(), dyex()
* and eydx() of x1 and x2, averaged (x_el_avg), where margins can follow the
* fit (not after limml, nor for the multinomial probit).
* Timing (CLAUDE.md, rule 16 from 1.1.0): with the environment variable
* DG_ONLY set to a model's name only that model's first case runs, and the
* rows go to <refdir>/timing_93_<model>.dta instead.
* The bundled-data cases (spec bundled; diag_stata_fits.do's dgbundled: each
* analysis's README example at the model-based SEs and its default SE type):
* el_avg and el_means of every covariate of the example.
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
global DG_ONLY : env DG_ONLY
local target "`refdir'/stata_diag_elas.dta"
if "$DG_ONLY" != "" local target "`refdir'/timing_93_$DG_ONLY.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
local lname = cond("$DG_ONLY" != "", "93_stata_elasticities_timing_$DG_ONLY", "93_stata_elasticities")
log using "`logdir'/`lname'.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
frame T: recast str16 family
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do
include validation/diag_stata_mata.do
include validation/diag_stata_fits.do

* dg93b: the bundled-data cases (Section 11.2): every covariate's
* elasticities, averaged and at the means
capture program drop dg93b
program define dg93b
    local neq : word count $DG_EQS
    forvalues i = 1/`neq' {
        local eq : word `i' of $DG_EQS
        if "`eq'" == "-" local eq ""
        local st : word `i' of $DG_STATS
        foreach mode in data means {
            local it ""
            local nm ""
            foreach v of global DG_COVS {
                foreach kd in eyex dyex eydx {
                    local it "`it';el|`v'=`kd'|`mode'|-"
                    local nm "`nm' `v'|`kd'"
                }
            }
            local blk = cond("`mode'" == "data", "el_avg", "el_means")
            dgm_block `blk' "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
        }
    }
end

capture program drop dg93
program define dg93
    if "$T_SPEC" == "bundled" {
        dg93b
        exit
    }
    local neq : word count $DG_EQS
    local kinds "eyex dyex eydx"
    if "$DG_NOLEV" == "1" local kinds "dyex"
    forvalues i = 1/`neq' {
        local eq : word `i' of $DG_EQS
        if "`eq'" == "-" local eq ""
        local st : word `i' of $DG_STATS
        foreach mode in data means {
            local it ""
            local nm ""
            foreach v in x1 x2 income wealth {
                foreach kd of local kinds {
                    local it "`it';el|`v'=`kd'|`mode'|-"
                    local nm "`nm' `v'|`kd'"
                }
            }
            local blk = cond("`mode'" == "data", "el_avg", "el_means")
            dgm_block `blk' "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
        }
        if "$DG_MARG" == "1" {
            local pr : word `i' of $DG_PRED
            if "`pr'" == "-" local pr ""
            local pr = subinstr("`pr'", "*", " ", .)
            foreach kd of local kinds {
                tempname MB MV
                * margins refuses eyex() and eydx() after xtreg, be
                * (r(459); Q-E1): no cross-check there
                capture quietly margins, `kd'(x1 x2) `pr'
                if _rc {
                    display as text "  margins, `kd'(): r(" _rc "), no cross-check"
                    continue
                }
                matrix `MB' = r(b)
                matrix `MV' = r(V)
                forvalues j = 1/2 {
                    local v : word `j' of x1 x2
                    tp x_el_avg "`eq'" "`v'" "`kd'" b `MB'[1,`j']
                    tp x_el_avg "`eq'" "`v'" "`kd'" se sqrt(`MV'[`j',`j'])
                }
            }
        }
    }
end

local t0 = clock(c(current_time), "hms")
dgfits dg93
if "$DG_ONLY" == "" dgbundled dg93
display "elapsed " %9.1f (clock(c(current_time), "hms") - `t0') / 1000 " s"
tsave "`target'"
log close ref
