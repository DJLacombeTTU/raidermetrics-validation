* 08_stata_pweight_reference.do
*
* Stata reference values for probability weights (PILOT_SPEC.md, Section 8).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\08_stata_pweight_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  validation/reference/stata_ols_pw_hc1.dta
*         validation/reference/stata_ols_pw_cluster.dta
*         validation/reference/stata_pw_edge_behavior.dta
*         validation/output/08_stata_pweight_reference.log
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* stata_ols_pw_<se>.dta have the long form of 01_stata_reference.do
* (quantity, row, col, value: b, V, r(table) and e() scalars), with e(sum_w)
* added to the scalars. stata_pw_edge_behavior.dta has the long form of
* 05_stata_edge_behavior.do (case, quantity, term, value), with e(sum_w) added.
* Values go straight from e() and r() into a frame. Nothing passes through
* formatted output.
*
* Reference files are immutable (CLAUDE.md, hard rule 1), so -save- has no
* -replace- option: if a reference file already exists, the do-file stops.
*
* Edge cases, each built from sim_ols_pw.dta in its stored row order (rows 1 to
* 15 are all in cluster 1):
*   (h) zero weights in rows 1 to 10, vce(robust)
*   (i) every weight in cluster 1 zero, vce(cluster)
*   (j) missing weights in rows 1 to 10, vce(robust)
*   (k) negative weights in rows 11 to 15, vce(robust) and vce(cluster)
*   (l) a constant dependent variable, vce(robust) and vce(cluster)
*   (m) intercept only, vce(robust) and vce(cluster)
*   (n) clustering on 5 groups (q = G - 1 = 4) and on 6 groups
*   (o) all weights 1, vce(robust) and vce(cluster)
*   (p) rows 1 to 3 missing, rows 4 to 6 zero, rows 7 to 9 negative, vce(cluster)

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
log using "`outdir'/08_stata_pweight_reference.log", replace text name(pwref)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

use "validation/data/sim_ols_pw.dta", clear
describe
label list
assert _N == 2000
assert inlist(f1, 1, 2, 3)
assert !missing(w) & w > 10/9 & w < 10
summarize y x1 x2 w cluster_id
tabulate f1
list cluster_id w in 1/15

* Save b, V, r(table) and the e() scalars to one reference file, as in
* 01_stata_reference.do, plus e(sum_w).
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

    foreach s in N sum_w r2 r2_a rmse F df_m df_r {
        frame post refout ("`s'") ("") ("") (e(`s'))
    }
    if "`e(clustvar)'" != "" {
        frame post refout ("N_clust") ("") ("") (e(N_clust))
    }

    frame refout: save "`file'"
    frame drop refout
    display as text "saved `file'"
end

* Robust (HC1), the default with pweights
regress y x1 x2 i.f1 [pweight=w], vce(robust)
save_ref "`refdir'/stata_ols_pw_hc1.dta"

* Clustered (CR1)
regress y x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
save_ref "`refdir'/stata_ols_pw_cluster.dta"

* Edge cases ------------------------------------------------------------------
capture frame drop edge
frame create edge str24 case str16 quantity str32 term double value

* Record the current fit, as in 05_stata_edge_behavior.do, plus e(sum_w).
* Call immediately after -regress-.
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
    foreach s in N sum_w rank r2 r2_a rmse F df_m df_r N_clust {
        frame post edge ("`case'") ("`s'") ("") (e(`s'))
    }
    display as text "terms: `terms'"
    display as text "e(N) = " e(N) ", e(sum_w) = " %21.0g e(sum_w) ", e(rank) = " e(rank) ", e(df_m) = " e(df_m) ", e(df_r) = " e(df_r) ", e(N_clust) = " e(N_clust)
    display as text "e(r2) = " %21.0g e(r2) ", e(r2_a) = " %21.0g e(r2_a) ", e(rmse) = " %21.0g e(rmse) ", e(F) = " %21.0g e(F)
    matrix list `T', format(%21.0g)
end

* (h) Zero weights in rows 1 to 10 -------------------------------------------
preserve
replace w = 0 in 1/10
regress y x1 x2 i.f1 [pweight=w], vce(robust)
post_case "h_zero_hc1"
restore

* (i) Every weight in cluster 1 zero -----------------------------------------
preserve
replace w = 0 if cluster_id == 1
count if cluster_id == 1
regress y x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
post_case "i_zerocluster_cluster"
restore

* (j) Missing weights in rows 1 to 10 ----------------------------------------
preserve
replace w = . in 1/10
regress y x1 x2 i.f1 [pweight=w], vce(robust)
post_case "j_missing_hc1"
restore

* (k) Negative weights in rows 11 to 15 --------------------------------------
preserve
replace w = -w in 11/15
regress y x1 x2 i.f1 [pweight=w], vce(robust)
post_case "k_negative_hc1"
regress y x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
post_case "k_negative_cluster"
restore

* (l) Constant dependent variable --------------------------------------------
preserve
generate double yc = 1
regress yc x1 x2 i.f1 [pweight=w], vce(robust)
post_case "l_const_hc1"
regress yc x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
post_case "l_const_cluster"
restore

* (m) Intercept only ---------------------------------------------------------
regress y [pweight=w], vce(robust)
post_case "m_interceptonly_hc1"
regress y [pweight=w], vce(cluster cluster_id)
post_case "m_interceptonly_cluster"

* (n) 5 groups (q = G - 1) and 6 groups with 4 slopes ------------------------
preserve
generate long g5 = mod(cluster_id, 5) + 1
generate long g6 = mod(cluster_id, 6) + 1
regress y x1 x2 i.f1 [pweight=w], vce(cluster g5)
post_case "n_cluster_5groups"
regress y x1 x2 i.f1 [pweight=w], vce(cluster g6)
post_case "n_cluster_6groups"
restore

* (o) All weights 1 ----------------------------------------------------------
preserve
generate double w1 = 1
regress y x1 x2 i.f1 [pweight=w1], vce(robust)
post_case "o_unit_hc1"
regress y x1 x2 i.f1 [pweight=w1], vce(cluster cluster_id)
post_case "o_unit_cluster"
restore

* (p) Missing, zero and negative weights in one fit --------------------------
preserve
replace w = . in 1/3
replace w = 0 in 4/6
replace w = -w in 7/9
list cluster_id w in 1/10
regress y x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
post_case "p_mixed_cluster"
restore

frame edge: save "`refdir'/stata_pw_edge_behavior.dta"

display "08_stata_pweight_reference.do finished"
log close pwref
