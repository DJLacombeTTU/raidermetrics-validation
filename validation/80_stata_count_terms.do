* 80_stata_count_terms.do
*
* The Stata references for Poisson and negative binomial regression with
* terms (INTERACTIONS_SPEC.md, Section 9.2, pipeline 80): poisson and nbreg
* (NB2) on sim_terms_count with every term kind and exposure(months), under
* every SE type of the analysis, unweighted and with [pweight = w]; Poisson
* on a non-integer outcome (pseudo-maximum likelihood, decisions 7 and 7a);
* and the edge cases of Section 12 that have a numeric result. It runs once:
* its file is a reference file, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\80_stata_count_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do.
*
* Reads   <datadir>/sim_terms_count.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_count.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 80_stata_count_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Every fit at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), with
* exposure(months). The main model: ycnt on terms_stata_lib.do's local main.
* Models poisson and nb2 (nbreg, its ln alpha as lnalpha); cases oim,
* robust, cluster, pw_robust, pw_cluster; and model poisson_ni, poisson on
* ynonint (a non-negative outcome, 30% of it not whole numbers), cases oim
* and robust. Blocks, each case:
*   coef         r(table) and e(V) (lnalpha included for NB2)
*   fit          N, N_clust, ll
*   ratio        poisson, irr and nbreg, irr (incidence-rate ratios; lnalpha
*                as it is)
*   ame ... dif_f1_x2   tmain_margins on the expected count, predict(n)
*                (exposure included; margins' default)
*   tp_x3        the turning point of x3 (tturn)
*   tterm, tvar  LR under oim (tlr, by constraints), Wald otherwise
* The edge cases (Section 12; terms_stata_lib.do's e_<case>), under oim and
* cluster (t08 under pw_robust and pw_cluster), poisson and nb2, with coef,
* fit and tedge_margins; t24 also the turning point of x6.
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
* script 74a's data: in the same folder when RAIDERMETRICS_REF_DIR is set
global T_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_terms_count.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_count.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/80_stata_count_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
which poisson
which nbreg
include validation/terms_stata_lib.do

use "$T_DATADIR/sim_terms_count.dta", clear
global T_FAM count
global T_LREQ ""

capture program drop fitpost
program define fitpost
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V'
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    tp fit "" "" "" ll e(ll)
    assert e(converged) == 1
    quietly `e(cmd)', irr
    matrix `T' = r(table)
    tpcoef ratio `T'
end

foreach model in poisson nb2 poisson_ni {
    global T_MODEL `model'
    local cmd = cond("`model'" == "nb2", "nbreg", "poisson")
    local y = cond("`model'" == "poisson_ni", "ynonint", "ycnt")
    local cases "oim robust cluster pw_robust pw_cluster"
    if "`model'" == "poisson_ni" local cases "oim robust"
    foreach cs of local cases {
        display as text _n "================ `model' main `cs'"
        global T_CASE `cs'
        global T_SPEC main
        local wexp ""
        local wsum ""
        if substr("`cs'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wsum "[aweight = w]"
        }
        local vce "vce(oim)"
        if inlist("`cs'", "robust", "pw_robust") local vce "vce(robust)"
        if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
        local fitcmd "`cmd' `y' `main' `wexp', exposure(months) `vce' `TOL' nolog"
        `fitcmd'
        fitpost
        tmain_margins "`wsum'" ""
        tturn tp_x3 x3 x3 c.x3#c.x3
        local lr = cond("`cs'" == "oim", "lr", "wald")
        tmain_tests `lr' "`fitcmd'"
    }
    if "`model'" == "poisson_ni" continue
    foreach e of local edges {
        local cases "oim cluster"
        if "`e'" == "t08" local cases "pw_robust pw_cluster"
        foreach cs of local cases {
            display as text _n "================ `model' `e' `cs'"
            global T_CASE `cs'
            global T_SPEC `e'
            local wexp ""
            local wsum ""
            if substr("`cs'", 1, 3) == "pw_" {
                local wexp "[pweight = w]"
                local wsum "[aweight = w]"
            }
            local vce "vce(oim)"
            if "`cs'" == "pw_robust" local vce "vce(robust)"
            if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
            `cmd' ycnt `e_`e'' `wexp', exposure(months) `vce' `TOL' nolog
            fitpost
            tedge_margins `e' "`wsum'" ""
            if "`e'" == "t24" tturn tp_x6 x6 x6 c.x6#c.x6
        }
    }
}

tsave "`refdir'/stata_terms_count.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
