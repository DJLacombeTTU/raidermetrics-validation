* 76_stata_binreg_terms.do
*
* The Stata references for Binary Regression with terms (INTERACTIONS_SPEC.md,
* Section 9.2, pipeline 76): logit and probit on sim_terms_binary with every
* term kind, under every SE type of the analysis, unweighted and with
* [pweight = w]; and the edge cases of Section 12 that have a numeric result.
* It runs once: its file is a reference file, written without replace, and
* never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\76_stata_binreg_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do.
*
* Reads   <datadir>/sim_terms_binary.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_binreg.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 76_stata_binreg_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Every fit at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) (as
* LOGIT_SPEC.md, Section 1). The main model (spec main): ybin on the terms of
* terms_stata_lib.do's local main (a covariate product, a factor x covariate
* product, a factor x factor product, a product with a 0/1 covariate and a
* square). Models logit and probit; cases:
*   oim         vce(oim)
*   robust      vce(robust)
*   cluster     vce(cluster cluster_id)
*   pw_robust   [pweight = w], vce(robust)
*   pw_cluster  [pweight = w], vce(cluster cluster_id)
* Blocks, each case (the long form of terms_stata_lib.do):
*   coef         r(table) and e(V)
*   fit          N, N_clust, ll
*   ratio        logit only: r(table) of logit, or (odds ratios, product and
*                square columns included; Section 3.9, ratio_product)
*   ame, mem, mem_at, pm_f1, pm_f2, mod_x2, cme_*, cmeu_*, dif_*, difu_*
*                tmain_margins, on Pr(ybin)
*   tp_x3        the turning point of x3 (tturn)
*   tterm, tvar  each term, and each variable with all its terms (Section
*                3.9): likelihood ratio under oim (unweighted; tlr, by
*                constraints), Wald chi2 (testparm) otherwise
* The edge cases (Section 12; terms_stata_lib.do's e_<case>), each under oim
* and cluster (t08 under pw_robust and pw_cluster), with coef, fit and the
* margins of tedge_margins; t24 also the turning point of x6.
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
capture confirm file "`refdir'/stata_terms_binreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_binreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/76_stata_binreg_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
which logit
which probit
include validation/terms_stata_lib.do

use "$T_DATADIR/sim_terms_binary.dta", clear
global T_FAM binary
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
    if "`e(cmd)'" == "logit" {
        quietly logit, or
        matrix `T' = r(table)
        tpcoef ratio `T'
    }
end

foreach model in logit probit {
    global T_MODEL `model'
    foreach cs in oim robust cluster pw_robust pw_cluster {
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
        local fitcmd "`model' ybin `main' `wexp', `vce' `TOL' nolog"
        `fitcmd'
        fitpost
        tmain_margins "`wsum'" ""
        tturn tp_x3 x3 x3 c.x3#c.x3
        local lr = cond("`cs'" == "oim", "lr", "wald")
        tmain_tests `lr' "`fitcmd'"
    }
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
            `model' ybin `e_`e'' `wexp', `vce' `TOL' nolog
            fitpost
            tedge_margins `e' "`wsum'" ""
            if "`e'" == "t24" tturn tp_x6 x6 x6 c.x6#c.x6
        }
    }
}

tsave "`refdir'/stata_terms_binreg.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
