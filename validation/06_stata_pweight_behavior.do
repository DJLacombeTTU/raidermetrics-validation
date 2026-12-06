* 06_stata_pweight_behavior.do
*
* Exploratory: how Stata's -regress- handles probability weights, [pweight=w],
* under each of the four vce() options the OLS analysis offers. It informs the
* design of probability weights for version 0.2 (PILOT_SPEC.md). Nothing it
* writes is a reference file.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\06_stata_pweight_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/data/sim_ols.dta
* Writes  validation/output/06_stata_pweight_behavior.log
*         validation/output/06_sim_ols_w.dta        the data with w added
*         validation/output/06_stata_pweight_results.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* The weight is w = exp(0.5 x1 + 0.5 e), e ~ N(0, 1): positive, and larger
* for larger x1, as an inverse sampling probability would be if units with
* small x1 were oversampled.
*
* Parts
*   1  Which vce() options -regress- allows with pweights
*   2  Degrees of freedom and stored results of each allowed fit
*   3  R-squared, adjusted R-squared, root MSE, F and V recomputed in Mata
*      from candidate formulas, to show which ones Stata uses
*   4  Rescaled weights (10 w) and unit weights (w = 1)
*   5  Zero, negative and missing weights
*
* The results file is in long form, as in 05_stata_edge_behavior.do: case,
* quantity, term, value.

version 19
clear all
set more off

local outdir : env RAIDERMETRICS_REF_DIR
if "`outdir'" == "" local outdir "validation/output"
local outdir = subinstr("`outdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/06_stata_pweight_behavior.log", replace text name(pw)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

capture frame drop pw
frame create pw str24 case str16 quantity str32 term double value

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
            frame post pw ("`case'") ("`q'") ("`tj'") (`T'[`i', `j'])
        }
    }
    foreach s in N sum_w rank r2 r2_a rmse F df_m df_r N_clust {
        frame post pw ("`case'") ("`s'") ("") (e(`s'))
    }
    display as text "e(wtype) = `e(wtype)', e(wexp) = `e(wexp)', e(vce) = `e(vce)', e(vcetype) = `e(vcetype)'"
    display as text "e(N) = " e(N) ", e(sum_w) = " %21.0g e(sum_w) ", e(rank) = " e(rank) ", e(df_m) = " e(df_m) ", e(df_r) = " e(df_r) ", e(N_clust) = " e(N_clust)
    display as text "e(r2) = " %21.0g e(r2) ", e(r2_a) = " %21.0g e(r2_a) ", e(rmse) = " %21.0g e(rmse) ", e(F) = " %21.0g e(F)
end

* Recompute the current fit from candidate formulas and compare with e().
* Uses y, x1, x2, d2, d3 and w over the rows where touse == 1; the data must be
* sorted by cluster_id for the clustered case.
mata:
mata set matastrict off
void pw_check(string scalar se)
{
    y = st_data(., "y", "touse")
    X = st_data(., ("x1", "x2", "d2", "d3"), "touse"), J(rows(y), 1, 1)
    w = st_data(., "w", "touse")
    n = rows(y)
    k = cols(X)
    q = k - 1
    W = sum(w)

    XWXi = invsym(cross(X, w, X))
    b = XWXi * cross(X, w, y)
    u = y - X * b
    rss = sum(w :* u:^2)
    ybar = sum(w :* y) / W
    tss = sum(w :* (y :- ybar):^2)

    if (se == "hc1") {
        V = n / (n - k) * XWXi * cross(X, (w :* u):^2, X) * XWXi
        dfr = n - k
    }
    else if (se == "hc3") {
        h = w :* rowsum((X * XWXi) :* X)
        V = XWXi * cross(X, ((w :* u) :/ (1 :- h)):^2, X) * XWXi
        dfr = n - k
    }
    else {
        info = panelsetup(st_data(., "cluster_id", "touse"), 1)
        G = rows(info)
        S = J(G, k, .)
        sc = X :* (w :* u)
        for (j = 1; j <= G; j++) {
            S[j, .] = colsum(panelsubmatrix(sc, j, info))
        }
        V = G / (G - 1) * (n - 1) / (n - k) * XWXi * cross(S, S) * XWXi
        dfr = G - 1
    }

    r2 = 1 - rss / tss
    r2a_n = 1 - (1 - r2) * (n - 1) / (n - k)
    r2a_W = 1 - (1 - r2) * (W - 1) / (W - k)
    rmse_norm = sqrt(n / W * rss / (n - k))
    rmse_raw = sqrt(rss / (n - k))
    rmse_W = sqrt(rss / (W - k))
    F = b[1..q]' * invsym(V[1..q, 1..q]) * b[1..q] / q

    er2a = st_numscalar("e(r2_a)")
    if (rows(er2a) == 0) er2a = .

    printf("{txt}pw_check(%s): n = %g, k = %g, sum of weights W = %21.0g\n", se, n, k, W)
    printf("  b:  mreldif(formula, e(b)) = %9.3e\n", mreldif(b', st_matrix("e(b)")))
    printf("  V:  mreldif(formula, e(V)) = %9.3e\n", mreldif(V, st_matrix("e(V)")))
    printf("  df_r: formula = %g, e(df_r) = %g\n", dfr, st_numscalar("e(df_r)"))
    printf("  r2 = 1 - sum(w u^2)/sum(w (y - ybar_w)^2) = %21.0g, e(r2) = %21.0g, reldif = %9.3e\n", r2, st_numscalar("e(r2)"), reldif(r2, st_numscalar("e(r2)")))
    printf("  r2_a with (n-1)/(n-k) = %21.0g, with (W-1)/(W-k) = %21.0g, e(r2_a) = %21.0g\n", r2a_n, r2a_W, er2a)
    printf("  rmse: sqrt((n/W) sum(w u^2)/(n-k)) = %21.0g\n", rmse_norm)
    printf("        sqrt(sum(w u^2)/(n-k))       = %21.0g\n", rmse_raw)
    printf("        sqrt(sum(w u^2)/(W-k))       = %21.0g\n", rmse_W)
    printf("        e(rmse)                      = %21.0g\n", st_numscalar("e(rmse)"))
    printf("  F = b_s' inv(V_s) b_s / q = %21.0g, e(F) = %21.0g, reldif = %9.3e\n", F, st_numscalar("e(F)"), reldif(F, st_numscalar("e(F)")))
}
end

use "validation/data/sim_ols.dta", clear
sort cluster_id, stable
set seed 20261027
generate double w = exp(0.5 * x1 + 0.5 * rnormal())
label variable w "Probability weight"
generate byte d2 = f1 == 2
generate byte d3 = f1 == 3
summarize w, detail
correlate w x1
save "`outdir'/06_sim_ols_w.dta", replace

* Part 1: which vce() options are allowed with pweights ----------------------
display as text _n "Part 1: [pweight=w] with each vce() option"

display as text _n "-- no vce() option"
regress y x1 x2 i.f1 [pweight=w]
post_case "p1_default"

display as text _n "-- vce(ols)"
capture noisily regress y x1 x2 i.f1 [pweight=w], vce(ols)
local rc = _rc
display as text "return code: " `rc'

display as text _n "-- vce(robust)"
capture noisily regress y x1 x2 i.f1 [pweight=w], vce(robust)
local rc = _rc
display as text "return code: " `rc'
if `rc' == 0 post_case "p1_robust"

display as text _n "-- vce(hc3)"
capture noisily regress y x1 x2 i.f1 [pweight=w], vce(hc3)
local rc_hc3 = _rc
display as text "return code: " `rc_hc3'
if `rc_hc3' == 0 post_case "p1_hc3"

display as text _n "-- vce(cluster cluster_id)"
capture noisily regress y x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
local rc = _rc
display as text "return code: " `rc'
if `rc' == 0 post_case "p1_cluster"

* Part 2: stored results ------------------------------------------------------
display as text _n "Part 2: stored results"
regress y x1 x2 i.f1 [pweight=w], vce(robust)
ereturn list
regress y x1 x2 i.f1 [pweight=w], vce(cluster cluster_id)
ereturn list

* Part 3: formulas ------------------------------------------------------------
display as text _n "Part 3: formulas, with f1 as explicit dummies d2, d3"
regress y x1 x2 d2 d3 [pweight=w], vce(robust)
capture drop touse
generate byte touse = e(sample)
mata: pw_check("hc1")

if `rc_hc3' == 0 {
    regress y x1 x2 d2 d3 [pweight=w], vce(hc3)
    capture drop touse
    generate byte touse = e(sample)
    mata: pw_check("hc3")
}

regress y x1 x2 d2 d3 [pweight=w], vce(cluster cluster_id)
capture drop touse
generate byte touse = e(sample)
mata: pw_check("cluster")

* Part 4: rescaled and unit weights -------------------------------------------
display as text _n "Part 4: rescaled weights (10 w) and unit weights"
generate double w10 = 10 * w
foreach v in "robust" "cluster cluster_id" {
    quietly regress y x1 x2 i.f1 [pweight=w], vce(`v')
    matrix b_a = e(b)
    matrix V_a = e(V)
    local r2_a = e(r2)
    local rmse_a = e(rmse)
    local F_a = e(F)
    regress y x1 x2 i.f1 [pweight=w10], vce(`v')
    matrix b_b = e(b)
    matrix V_b = e(V)
    display as text "vce(`v'), 10 w against w: mreldif(b) = " %9.3e mreldif(b_a, b_b) ", mreldif(V) = " %9.3e mreldif(V_a, V_b)
    display as text "  r2 reldif = " %9.3e reldif(`r2_a', e(r2)) ", rmse reldif = " %9.3e reldif(`rmse_a', e(rmse)) ", F reldif = " %9.3e reldif(`F_a', e(F))
}

generate double w1 = 1
foreach v in "robust" "cluster cluster_id" {
    quietly regress y x1 x2 i.f1, vce(`v')
    matrix b_a = e(b)
    matrix V_a = e(V)
    local r2_a = e(r2)
    local rmse_a = e(rmse)
    local F_a = e(F)
    quietly regress y x1 x2 i.f1 [pweight=w1], vce(`v')
    matrix b_b = e(b)
    matrix V_b = e(V)
    display as text "vce(`v'), w = 1 against unweighted: mreldif(b) = " %9.3e mreldif(b_a, b_b) ", mreldif(V) = " %9.3e mreldif(V_a, V_b)
    display as text "  r2 reldif = " %9.3e reldif(`r2_a', e(r2)) ", rmse reldif = " %9.3e reldif(`rmse_a', e(rmse)) ", F reldif = " %9.3e reldif(`F_a', e(F))
}

* Part 5: zero, negative and missing weights ----------------------------------
display as text _n "Part 5: zero, negative and missing weights"

display as text _n "-- zero weights in rows 1 to 10 (cluster 1)"
generate double w0 = w
replace w0 = 0 in 1/10
list cluster_id w0 in 1/12
regress y x1 x2 i.f1 [pweight=w0], vce(robust)
post_case "p5_zero_robust"
matrix b_a = e(b)
matrix V_a = e(V)
local r2_a = e(r2)
local rmse_a = e(rmse)
regress y x1 x2 i.f1 [pweight=w] if _n > 10, vce(robust)
post_case "p5_dropped_robust"
matrix b_b = e(b)
matrix V_b = e(V)
display as text "zero weights against rows dropped: mreldif(b) = " %9.3e mreldif(b_a, b_b) ", mreldif(V) = " %9.3e mreldif(V_a, V_b) ", r2 reldif = " %9.3e reldif(`r2_a', e(r2)) ", rmse reldif = " %9.3e reldif(`rmse_a', e(rmse))

display as text _n "-- every weight in cluster 1 zero, clustered"
generate double w0c = w
replace w0c = 0 if cluster_id == 1
count if cluster_id == 1
regress y x1 x2 i.f1 [pweight=w0c], vce(cluster cluster_id)
post_case "p5_zerocluster"
matrix b_a = e(b)
matrix V_a = e(V)
regress y x1 x2 i.f1 [pweight=w] if cluster_id != 1, vce(cluster cluster_id)
post_case "p5_dropcluster"
matrix b_b = e(b)
matrix V_b = e(V)
display as text "cluster 1 zero-weighted against cluster 1 dropped: mreldif(b) = " %9.3e mreldif(b_a, b_b) ", mreldif(V) = " %9.3e mreldif(V_a, V_b)

display as text _n "-- one negative weight"
generate double wneg = w
replace wneg = -w in 1
capture noisily regress y x1 x2 i.f1 [pweight=wneg], vce(robust)
display as text "return code: " _rc
capture noisily regress y x1 x2 i.f1 [pweight=wneg], vce(cluster cluster_id)
display as text "return code: " _rc

display as text _n "-- missing weights in rows 1 to 10"
generate double wmiss = w
replace wmiss = . in 1/10
regress y x1 x2 i.f1 [pweight=wmiss], vce(robust)
post_case "p5_missing_robust"
matrix b_a = e(b)
matrix V_a = e(V)
quietly regress y x1 x2 i.f1 [pweight=w] if _n > 10, vce(robust)
matrix b_b = e(b)
matrix V_b = e(V)
display as text "missing weights against rows dropped: mreldif(b) = " %9.3e mreldif(b_a, b_b) ", mreldif(V) = " %9.3e mreldif(V_a, V_b)

display as text _n "-- every weight zero"
generate double wz = 0
capture noisily regress y x1 x2 i.f1 [pweight=wz], vce(robust)
display as text "return code: " _rc

frame pw: save "`outdir'/06_stata_pweight_results.dta", replace

display "06_stata_pweight_behavior.do finished"
log close pw
