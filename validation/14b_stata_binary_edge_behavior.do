* 14b_stata_binary_edge_behavior.do
*
* Exploratory, for version 0.3 (binary outcomes, Phase L2, stage A1): how
* Stata's -logit- and -probit- behave in the edge cases LOGIT_SPEC.md, Section
* 4, lists as "not explored in L0", (g) to (n), before the module's behavior
* in them is settled. Nothing it writes is a reference file.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\14b_stata_binary_edge_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/data/sim_binary.dta   (written by script 14)
* Writes  validation/output/14b_stata_binary_edge_behavior.log
*         validation/output/14b_stata_binary_edge_behavior.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Cases, each for logit and probit
*   g   a factor level that predicts failure perfectly
*   h   the reference (base) level predicts perfectly: h1 success, h2 failure
*   i   separation by a combination of covariates: i1 complete, i2 quasi-complete
*   j   intercept only: oim, robust, cluster, and [pweight] with cluster
*   k   few clusters with 4 slopes: 3, 5 (q = G - 1) and 6 clusters
*   l   a collinear predictor placed last
*   m   missing, zero and negative probability weights, separately and together
*   n   all weights 1, against the unweighted robust and clustered fits
*
* For each fit the log shows Stata's messages; the results file records the
* return code, e(N), e(N_clust), the omitted terms, the rank of e(V), the
* model test and convergence.

version 19
clear all
set more off

local outdir : env RAIDERMETRICS_REF_DIR
if "`outdir'" == "" local outdir "validation/output"
local outdir = subinstr("`outdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/14b_stata_binary_edge_behavior.log", replace text name(edge)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

capture frame drop eres
frame create eres str24 case str8 model double rc double N double N_clust double rank_V ///
    double chi2 double df_m double p str8 chi2type double converged double iterations str244 omitted

* Record the fit that just ran (or failed) with return code `rc'.
capture program drop show_fit
program define show_fit
    args case model rc
    if `rc' != 0 {
        display as text "`case' `model': return code `rc'"
        frame post eres ("`case'") ("`model'") (`rc') (.) (.) (.) (.) (.) (.) ("") (.) (.) ("")
        exit
    }
    tempname b
    matrix `b' = e(b)
    local names : colfullnames `b'
    local omitted ""
    foreach t of local names {
        if strpos("`t'", "o.") local omitted "`omitted' `t'"
    }
    mata: st_numscalar("e_rank_V", rank(st_matrix("e(V)")))
    display as text "`case' `model': return code 0; e(N) = " e(N) ", rows not used = " 2000 - e(N) ///
        ", e(N_clust) = " e(N_clust) ", rank of e(V) = " e_rank_V " of " colsof(`b')
    display as text "  omitted terms:`omitted'"
    display as text "  `e(chi2type)' chi2(" e(df_m) ") = " %21.0g e(chi2) ", p = " e(p) ///
        ", converged = " e(converged) ", iterations = " e(ic)
    frame post eres ("`case'") ("`model'") (0) (e(N)) (e(N_clust)) (e_rank_V) (e(chi2)) (e(df_m)) (e(p)) ///
        ("`e(chi2type)'") (e(converged)) (e(ic)) (strtrim("`omitted'"))
end

use "validation/data/sim_binary.dta", clear
assert _N == 2000
summarize ybin
tabulate f1 ybin

* (g) A factor level that predicts failure perfectly -----------------------------
display as text _n "Case g: a factor level that predicts failure perfectly"
preserve
generate byte f4 = f1
replace f4 = 4 if ybin == 0 & x1 < -1.5
label define f4l 1 "Low income" 2 "Middle income" 3 "High income" 4 "Non-events only"
label values f4 f4l
tabulate f4 ybin
foreach m in logit probit {
    display as text _n "-- g, `m'"
    capture noisily `m' ybin x1 x2 i.f4
    show_fit g `m' _rc
}
restore

* (h) The reference level predicts perfectly -------------------------------------
* The new level has code 0, the lowest, so i.f5 and i.f6 use it as the base.
display as text _n "Case h: the reference level predicts perfectly"
preserve
generate byte f5 = f1
replace f5 = 0 if ybin == 1 & x1 > 1.2
generate byte f6 = f1
replace f6 = 0 if ybin == 0 & x1 < -1.2
label define f5l 0 "Events only" 1 "Low income" 2 "Middle income" 3 "High income"
label define f6l 0 "Non-events only" 1 "Low income" 2 "Middle income" 3 "High income"
label values f5 f5l
label values f6 f6l
tabulate f5 ybin
tabulate f6 ybin
foreach m in logit probit {
    display as text _n "-- h1 (base level predicts success), `m'"
    capture noisily `m' ybin x1 x2 i.f5
    show_fit h1 `m' _rc
    display as text _n "-- h2 (base level predicts failure), `m'"
    capture noisily `m' ybin x1 x2 i.f6
    show_fit h2 `m' _rc
}
restore

* (i) Separation by a combination of covariates ----------------------------------
display as text _n "Case i: separation by a combination of covariates"
preserve
* i1: complete separation by x1 + x2; neither variable alone separates
generate byte ycomb = (x1 + x2 > 0.5)
* i2: quasi-complete separation by xa + xb (integers): s > 0 gives 1, s < 0
* gives 0, and the rows with s = 0 keep ybin, so both outcomes occur there
generate double xa = round(x1)
generate double xb = round(x2)
generate byte yq = cond(xa + xb > 0, 1, cond(xa + xb < 0, 0, ybin))
tabulate ycomb
tabulate yq
count if xa + xb == 0
foreach m in logit probit {
    display as text _n "-- i1 (complete, x1 + x2 > 0.5), `m'"
    capture noisily `m' ycomb x1 x2 i.f1
    show_fit i1 `m' _rc
    display as text _n "-- i2 (quasi-complete, xa + xb), `m'"
    capture noisily `m' yq xa xb i.f1
    show_fit i2 `m' _rc
}
restore

* (j) Intercept only -------------------------------------------------------------
display as text _n "Case j: intercept only"
foreach m in logit probit {
    foreach spec in oim robust cluster pw_cluster {
        local wt = cond("`spec'" == "pw_cluster", "[pweight=w]", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        display as text _n "-- j `spec', `m'"
        capture noisily `m' ybin `wt', vce(`vce')
        show_fit j_`spec' `m' _rc
    }
}

* (k) Few clusters with 4 slopes ------------------------------------------------
display as text _n "Case k: few clusters"
preserve
foreach g in 3 5 6 {
    generate byte g`g' = mod(cluster_id - 1, `g') + 1
}
foreach m in logit probit {
    foreach g in 3 5 6 {
        display as text _n "-- k, `g' clusters, `m'"
        capture noisily `m' ybin x1 x2 i.f1, vce(cluster g`g')
        show_fit k_G`g' `m' _rc
    }
}
restore

* (l) A collinear predictor placed last ------------------------------------------
display as text _n "Case l: a collinear predictor placed last"
preserve
generate double x3 = x1 + x2
foreach m in logit probit {
    display as text _n "-- l, `m'"
    capture noisily `m' ybin x1 x2 i.f1 x3
    show_fit l `m' _rc
}
restore

* (m) Missing, zero and negative probability weights ---------------------------
display as text _n "Case m: missing, zero and negative weights, [pweight=wm], vce(cluster cluster_id)"
display as text "Rows 1 to 3 are missing, 4 to 6 zero and 7 to 9 negative in the combined case; all are in cluster 1"
list cluster_id in 1/9, noobs clean
foreach m in logit probit {
    foreach c in missing zero negative all {
        preserve
        generate double wm = w
        if "`c'" == "missing" | "`c'" == "all" replace wm = . in 1/3
        if "`c'" == "zero" | "`c'" == "all" replace wm = 0 in 4/6
        if "`c'" == "negative" | "`c'" == "all" replace wm = -1 in 7/9
        display as text _n "-- m `c', `m'"
        capture noisily `m' ybin x1 x2 i.f1 [pweight=wm], vce(cluster cluster_id)
        local rc = _rc
        show_fit m_`c' `m' `rc'
        if `rc' == 0 {
            matrix bm = e(b)
            matrix Vm = e(V)
            * The same fit on only the rows with a positive weight
            quietly `m' ybin x1 x2 i.f1 [pweight=wm] if wm > 0 & !missing(wm), vce(cluster cluster_id)
            display as text "  against the fit on the rows with wm > 0: mreldif(b) = " %9.3e mreldif(bm, e(b)) ///
                ", mreldif(V) = " %9.3e mreldif(Vm, e(V)) ", e(N) there = " e(N)
        }
        restore
    }
}

* (n) All weights 1 ----------------------------------------------------------------
display as text _n "Case n: all weights 1"
preserve
generate double one = 1
foreach m in logit probit {
    foreach v in robust cluster {
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        quietly `m' ybin x1 x2 i.f1, vce(`vce')
        matrix bu = e(b)
        matrix Vu = e(V)
        local llu = e(ll)
        local chiu = e(chi2)
        display as text _n "-- n `v', `m'"
        capture noisily `m' ybin x1 x2 i.f1 [pweight=one], vce(`vce')
        show_fit n_`v' `m' _rc
        display as text "  against the unweighted `v' fit: mreldif(b) = " %9.3e mreldif(bu, e(b)) ///
            ", mreldif(V) = " %9.3e mreldif(Vu, e(V)) ", reldif(ll) = " %9.3e reldif(`llu', e(ll)) ///
            ", reldif(chi2) = " %9.3e reldif(`chiu', e(chi2)) ", chi2type " e(chi2type)
    }
}
restore

frame eres {
    list case model rc N N_clust rank_V df_m chi2type omitted, noobs abbreviate(10) separator(0)
    save "`outdir'/14b_stata_binary_edge_behavior.dta", replace
}

log close edge
