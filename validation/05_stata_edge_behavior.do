* 05_stata_edge_behavior.do
*
* How Stata's -regress- behaves in the edge cases the OLS pilot's estimator
* must match (PILOT_SPEC.md, Phase 3). Its results file is a reference, read by
* tests/testthat/test-edge-stata.R.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\05_stata_edge_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/data/sim_ols.dta
* Writes  validation/output/05_stata_edge_behavior.log
*         validation/reference/stata_edge_behavior.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Reference files are immutable (CLAUDE.md, hard rule 1), so -save- has no
* -replace- option: if the reference file already exists, the do-file stops.
*
* Cases, each built from sim_ols.dta:
*   (a) HC3 when a factor level has a single observation (h_ii = 1)
*   (b) a constant dependent variable
*   (c) intercept only, vce(cluster cluster_id)
*   (d) clustering on 3 groups with 4 slopes
*   (e) x3 = x1 + x2 placed last
*   (f) all "Low income" rows removed
*   (g) the boundary for (d): 5 groups (q = G - 1 = 4) and 6 groups (q < G - 1)
*
* The results file is in long form: case, quantity, term, value. For each
* fit it holds every term's b, se, t and pvalue from r(table) (term names as
* Stata gives them, so omitted "o." and base "b." terms are visible), and the
* e() scalars N, rank, r2, r2_a, rmse, F, df_m, df_r and N_clust.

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
log using "`outdir'/05_stata_edge_behavior.log", replace text name(edge)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

capture frame drop edge
frame create edge str24 case str16 quantity str32 term double value

* Record the current fit. Call immediately after -regress-.
capture program drop post_case
program define post_case
    args case
    tempname T
    matrix `T' = r(table)
    local terms : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se t pvalue {
        local i = rownumb(`T', "`q'")
        forvalues j = 1/`k' {
            local tj : word `j' of `terms'
            frame post edge ("`case'") ("`q'") ("`tj'") (`T'[`i', `j'])
        }
    }
    foreach s in N rank r2 r2_a rmse F df_m df_r N_clust {
        frame post edge ("`case'") ("`s'") ("") (e(`s'))
    }
    display as text "terms: `terms'"
    display as text "e(N) = " e(N) ", e(rank) = " e(rank) ", e(df_m) = " e(df_m) ", e(df_r) = " e(df_r) ", e(N_clust) = " e(N_clust)
    display as text "e(r2) = " %21.0g e(r2) ", e(r2_a) = " %21.0g e(r2_a) ", e(rmse) = " %21.0g e(rmse) ", e(F) = " %21.0g e(F)
    matrix list `T', format(%21.0g)
end

use "validation/data/sim_ols.dta", clear

* (a) HC3 when a factor level has a single observation -----------------------
preserve
label define f1 4 "Singleton", add
replace f1 = 4 in 1
tabulate f1
regress y x1 x2 i.f1
predict double h, leverage
summarize h
list f1 h if f1 == 4
regress y x1 x2 i.f1, vce(hc3)
post_case "a_hc3_singleton"
regress y x1 x2 i.f1, vce(robust)
post_case "a_hc1_singleton"
restore

* (b) Constant dependent variable --------------------------------------------
preserve
generate double yc = 1
regress yc x1 x2 i.f1
post_case "b_const_classical"
regress yc x1 x2 i.f1, vce(robust)
post_case "b_const_hc1"
regress yc x1 x2 i.f1, vce(hc3)
post_case "b_const_hc3"
regress yc x1 x2 i.f1, vce(cluster cluster_id)
post_case "b_const_cluster"
restore

* (c) Intercept only, clustered ----------------------------------------------
regress y, vce(cluster cluster_id)
post_case "c_interceptonly_cluster"

* (d) Clustering on 3 groups with 4 slopes -----------------------------------
preserve
generate long g3 = mod(cluster_id, 3) + 1
tabulate g3
regress y x1 x2 i.f1, vce(cluster g3)
post_case "d_cluster_3groups"
restore

* (e) x3 = x1 + x2 placed last -----------------------------------------------
preserve
generate double x3 = x1 + x2
regress y x1 x2 x3 i.f1
post_case "e_collinear_last"
restore

* (f) All "Low income" rows removed ------------------------------------------
preserve
drop if f1 == 1
tabulate f1
regress y x1 x2 i.f1
post_case "f_no_low_income"
restore

* (g) Boundary for (d): q = G - 1 and q < G - 1 ------------------------------
preserve
generate long g5 = mod(cluster_id, 5) + 1
generate long g6 = mod(cluster_id, 6) + 1
regress y x1 x2 i.f1, vce(cluster g5)
post_case "g_cluster_5groups"
regress y x1 x2 i.f1, vce(cluster g6)
post_case "g_cluster_6groups"
restore

frame edge: save "`refdir'/stata_edge_behavior.dta"

display "05_stata_edge_behavior.do finished"
log close edge
