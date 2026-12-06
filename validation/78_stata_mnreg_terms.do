* 78_stata_mnreg_terms.do
*
* The Stata references for Multinomial Regression with terms
* (INTERACTIONS_SPEC.md, Section 9.2, pipeline 78): mlogit and mprobit on
* sim_terms_multinomial with every term kind, under every SE type of the
* analysis, unweighted and with [pweight = w]; and the edge cases of Section
* 12 that have a numeric result. It runs once: its file is a reference file,
* written without replace, and never modified afterwards (CLAUDE.md, hard
* rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\78_stata_mnreg_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do,
* terms_stata_mata.do and terms_stata_mi.do.
*
* Reads   <datadir>/sim_terms_multinomial.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_mnreg.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 78_stata_mnreg_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Every fit at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), with
* baseoutcome(1) (the first category, the module's base); mprobit at
* intpoints(100) (MULTINOMIAL_SPEC.md, MD4). The main model: ymn on
* terms_stata_lib.do's local main; every column enters both non-base
* equations (2, 3). Models mlogit and mprobit; cases oim, robust, cluster,
* pw_robust, pw_cluster. Blocks, each case:
*   coef         r(table) and e(V), each non-base equation (eq 2, 3; the base
*                equation's zeros are not posted)
*   fit          N, N_clust, ll
*   ratio        mlogit only: mlogit, rrr (relative risk ratios)
*   ame ... dif_f1_x2   tmain_margins for each outcome j = 1, 2, 3 (eq
*                out<j>, predict(outcome(#j))); for mprobit the margins
*                from terms_stata_mi.do's Mata formulas (tmi_main), margins'
*                own blocks kept as x_<block> cross-checks: its numerical
*                dydx() is about 1e-9 off (INTERACTIONS_SPEC.md, X1-F)
*   tterm, tvar  each term, and each variable with all its terms, in both
*                equations (Section 3.9; MULTINOMIAL_SPEC's predictor tests):
*                LR under oim (tlr, by constraints in both equations), Wald
*                otherwise
* No turning points: the category probabilities are not monotone in the
* indices (decision 10; T25).
* The edge cases (Section 12; terms_stata_lib.do's e_<case>), under oim and
* cluster (t08 under pw_robust and pw_cluster), mlogit and mprobit, with
* coef, fit and tedge_margins for each outcome (mprobit: tmi_edge in Mata,
* margins' blocks as x_<block>).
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
capture confirm file "`refdir'/stata_terms_mnreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_mnreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/78_stata_mnreg_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'; mprobit intpoints(100)"
which mlogit
which mprobit
include validation/terms_stata_lib.do
* the family "multinomial" is longer than the frame's str10: widened here,
* or the once-only checks (family == "$T_FAM") never match
frame T: recast str16 family
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do

use "$T_DATADIR/sim_terms_multinomial.dta", clear
global T_FAM multinomial
global T_LREQ "2 3"
global T_VARY ""
global T_CONSOPT ""
global T_SKIPEQ "1"

capture program drop fitpost
program define fitpost
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V' keepeq
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    tp fit "" "" "" ll e(ll)
    assert e(converged) == 1
    if "`e(cmd)'" == "mlogit" {
        quietly mlogit, rrr
        matrix `T' = r(table)
        tpcoef ratio `T' "" keepeq
    }
end

capture program drop mnmargins
program define mnmargins
    args wsum e
    forvalues j = 1/3 {
        if "`e'" == "" tmain_margins "`wsum'" "out`j'" "predict(outcome(#`j'))"
        else tedge_margins `e' "`wsum'" "out`j'" "predict(outcome(#`j'))"
    }
end

foreach model in mlogit mprobit {
    global T_MODEL `model'
    local ip = cond("`model'" == "mprobit", "intpoints(100)", "")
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
        local fitcmd "`model' ymn `main' `wexp', baseoutcome(1) `vce' `ip' `TOL' nolog"
        `fitcmd'
        fitpost
        mnmargins "`wsum'"
        * the multinomial probit's margins in Mata (X1-F): margins' numerical
        * dydx() is about 1e-9 off; its blocks are kept as x_<block>
        if "`model'" == "mprobit" {
            local wvar = cond("`wsum'" != "", "w", "")
            tmi_xcheck ame mem pm_f1 pm_f2 cme_x1_x2 dif_x1_x2 cmeu_x1_x2 difu_x1_x2 cme_x1_treat dif_x1_treat cme_x2_f1 dif_x2_f1 cme_f1_f2 dif_f1_f2 cme_f1_x2 dif_f1_x2
            tmi_setup mnp probit "`wvar'" ""
            forvalues j = 1/3 {
                tmi_main "out`j'" `j' "`wsum'"
            }
        }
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
            `model' ymn `e_`e'' `wexp', baseoutcome(1) `vce' `ip' `TOL' nolog
            fitpost
            mnmargins "`wsum'" `e'
            if "`model'" == "mprobit" {
                local wvar = cond("`wsum'" != "", "w", "")
                tmi_xcheck ame pm_f1 cme_x1_x2
                global T_ETERMS "`e_`e''"
                tmi_setup mnp probit "`wvar'" ""
                forvalues j = 1/3 {
                    tmi_edge `e' "out`j'" `j' "`wsum'"
                }
            }
        }
    }
}

tsave "`refdir'/stata_terms_mnreg.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
