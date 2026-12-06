* 01_stata_reference.do
*
* Stata reference values for the OLS pilot (PILOT_SPEC.md, Section 3).
* Run in batch mode from the repository root:
*   & "C:\Program Files\Stata19\StataSE-64.exe" /e do validation\01_stata_reference.do
*
* Reads   validation/data/sim_ols.dta
* Writes  validation/reference/stata_ols_classical.dta
*         validation/reference/stata_ols_hc1.dta
*         validation/reference/stata_ols_hc3.dta
*         validation/reference/stata_ols_cluster.dta
*         validation/reference/stata_ols_interceptonly.dta
*         validation/output/01_stata_reference.log
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Each reference file is in long form, one value per row, stored as double:
*   quantity  "b", "V", "table", or the name of an e() scalar
*   row       term name for b; row term for V; r(table) row name for table
*   col       column term for V and table; empty otherwise
*   value     the value at full double precision
* Term names are Stata's own (x1, x2, 1b.f1, 2.f1, 3.f1, _cons).
* Values go straight from e() and r() into a frame. Nothing passes through
* formatted output.
*
* Reference files are immutable (CLAUDE.md, hard rule 1), so -save- has no
* -replace- option: if a reference file already exists, the do-file stops.

version 19
clear all
set more off

local refdir : env RAIDERMETRICS_REF_DIR
local outdir "validation/output"
if "`refdir'" != "" local outdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/01_stata_reference.log", replace text name(ref)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

use "validation/data/sim_ols.dta", clear
describe
label list
assert _N == 2000
assert inlist(f1, 1, 2, 3)
summarize y x1 x2 cluster_id
tabulate f1

* Save b, V, r(table) and the requested e() scalars to one reference file.
* Call it immediately after -regress-, while r(table) is still current.
capture program drop save_ref
program define save_ref
    args file
    tempname B V T
    matrix `T' = r(table)
    matrix `B' = e(b)
    matrix `V' = e(V)

    local terms : colfullnames `B'
    local tabrows : rownames `T'
    local k = colsof(`B')
    local nt = rowsof(`T')

    capture frame drop refout
    frame create refout str32 quantity str32 row str32 col double value

    forvalues j = 1/`k' {
        local cj : word `j' of `terms'
        frame post refout ("b") ("`cj'") ("") (`B'[1, `j'])
        forvalues i = 1/`k' {
            local ri : word `i' of `terms'
            frame post refout ("V") ("`ri'") ("`cj'") (`V'[`i', `j'])
        }
        forvalues i = 1/`nt' {
            local ti : word `i' of `tabrows'
            frame post refout ("table") ("`ti'") ("`cj'") (`T'[`i', `j'])
        }
    }

    foreach s in N r2 r2_a rmse F df_m df_r {
        frame post refout ("`s'") ("") ("") (e(`s'))
    }
    if "`e(clustvar)'" != "" {
        frame post refout ("N_clust") ("") ("") (e(N_clust))
    }

    frame refout: save "`file'"
    frame drop refout
    display as text "saved `file'"
end

* Classical
regress y x1 x2 i.f1
save_ref "`refdir'/stata_ols_classical.dta"

* Robust (HC1)
regress y x1 x2 i.f1, vce(robust)
save_ref "`refdir'/stata_ols_hc1.dta"

* Robust (HC3)
regress y x1 x2 i.f1, vce(hc3)
save_ref "`refdir'/stata_ols_hc3.dta"

* Clustered (CR1)
regress y x1 x2 i.f1, vce(cluster cluster_id)
save_ref "`refdir'/stata_ols_cluster.dta"

* Intercept only, classical: settles how Stata reports the F test
regress y
display "intercept-only e(F) = " e(F) ", e(df_m) = " e(df_m) ", e(df_r) = " e(df_r)
save_ref "`refdir'/stata_ols_interceptonly.dta"

display "01_stata_reference.do finished"
log close ref
