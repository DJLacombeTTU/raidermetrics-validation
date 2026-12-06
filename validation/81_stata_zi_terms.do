* 81_stata_zi_terms.do
*
* The Stata references for the zero-inflated count models with terms
* (INTERACTIONS_SPEC.md, Section 9.2, pipeline 81): zip and zinb on
* sim_terms_zi with every term kind in the count equation (decision 5) and
* exposure(months), the inflation equation's main effects x2 and i.f1, under
* every SE type of the analysis, unweighted and with [pweight = w]; and the
* edge cases of Section 12 that have a numeric result. It runs once: its
* file is a reference file, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\81_stata_zi_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do,
* terms_stata_mata.do and terms_stata_mi.do (the margins in Mata).
*
* Reads   <datadir>/sim_terms_zi.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_zi.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 81_stata_zi_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Every fit at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), logit
* inflation, exposure(months). The main model: yzi on terms_stata_lib.do's
* local main in the count equation, inflate(x2 i.f1). Models zip and zinb;
* cases oim, robust, cluster, pw_robust, pw_cluster. Blocks, each case:
*   coef         r(table) and e(V), both equations and lnalpha (eq yzi,
*                inflate, /)
*   fit          N, N_clust, ll
*   ratio        zip, irr / zinb, irr: r(table), the incidence-rate ratios of
*                the count equation (the other equations as Stata leaves them)
*   ame ... dif_f1_x2   E(y) = (1 - pi) mu, predict(n), margins' default (x2
*                and f1 change both equations): the blocks of tmain_margins,
*                computed with their Jacobians from the analytic derivatives
*                in Mata (terms_stata_mi.do's tmi_main): margins' numerical
*                dydx() is about 1e-8 off, which fails the decision rule on
*                small effects and tail p-values (X1 Stage A; the owner's
*                decision 1 of 2026-11-15, 82's precedent)
*   x_ame ... x_dif_f1_x2   margins' own results (tmain_margins), reported
*                as cross-checks, not references; mem_at and mod_x2 are
*                margins' r(at) and the moderator's values
*   tp_x3        the turning point of x3 in the count equation (tturn)
*   tterm, tvar  the count equation's columns (T_LREQ yzi): LR under oim (tlr,
*                by constraints), Wald otherwise
*   tvar_both    each variable that is in both equations (x2, f1), its
*                columns in both: the same tests (Section 3.9 does not say
*                whether the inflation equation's columns belong to a
*                variable's test; both are referenced, X4 chooses)
* The edge cases (Section 12; terms_stata_lib.do's e_<case>, in the count
* equation, inflate(x2 i.f1) unchanged), under oim and cluster (t08 under
* pw_robust and pw_cluster), zip and zinb, with coef, fit and the blocks of
* tedge_margins in Mata (tmi_edge, with the inflation equation's x2 and f1
* among the effects, as dydx(*) has them), margins' own under x_<block>; t24
* also the turning point of x6.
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
capture confirm file "`refdir'/stata_terms_zi.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_zi.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/81_stata_zi_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
which zip
which zinb
include validation/terms_stata_lib.do
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do

use "$T_DATADIR/sim_terms_zi.dta", clear
global T_FAM zi
global T_LREQ "yzi"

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
    quietly `e(cmd)', irr
    matrix `T' = r(table)
    tpcoef ratio `T' "" keepeq
end

foreach model in zip zinb {
    global T_MODEL `model'
    foreach cs in oim robust cluster pw_robust pw_cluster {
        display as text _n "================ `model' main `cs'"
        global T_CASE `cs'
        global T_SPEC main
        local wexp ""
        local wsum ""
        local wvar ""
        if substr("`cs'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wsum "[aweight = w]"
            local wvar "w"
        }
        local vce "vce(oim)"
        if inlist("`cs'", "robust", "pw_robust") local vce "vce(robust)"
        if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
        local fitcmd "`model' yzi `main' `wexp', inflate(x2 i.f1) exposure(months) `vce' `TOL' nolog"
        `fitcmd'
        fitpost
        tmain_margins "`wsum'" ""
        * the references in Mata; margins' own results as x_ cross-checks
        tmi_xcheck ame mem pm_f1 pm_f2 cme_x1_x2 dif_x1_x2 cmeu_x1_x2 difu_x1_x2 cme_x1_treat dif_x1_treat cme_x2_f1 dif_x2_f1 cme_f1_f2 dif_f1_f2 cme_f1_x2 dif_f1_x2
        tmi_setup zi logit "`wvar'" months
        tmi_main "" n "`wsum'"
        tturn tp_x3 x3 yzi:x3 yzi:c.x3#c.x3
        local lr = cond("`cs'" == "oim", "lr", "wald")
        global T_LREQ "yzi"
        tmain_tests `lr' "`fitcmd'"
        * a variable in both equations, every column of it in both
        global T_LREQ "yzi inflate"
        if "`lr'" == "lr" {
            tlr tvar_both x2 "x2 c.x1#c.x2 i.f1#c.x2" "`fitcmd'"
            tlr tvar_both f1 "i.f1 i.f1#c.x2 i.f1#i.f2" "`fitcmd'"
        }
        else {
            twald tvar_both x2 "x2 c.x1#c.x2 i.f1#c.x2"
            twald tvar_both f1 "i.f1 i.f1#c.x2 i.f1#i.f2"
        }
        global T_LREQ "yzi"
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
            local wvar ""
            if substr("`cs'", 1, 3) == "pw_" {
                local wexp "[pweight = w]"
                local wsum "[aweight = w]"
                local wvar "w"
            }
            local vce "vce(oim)"
            if "`cs'" == "pw_robust" local vce "vce(robust)"
            if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
            `model' yzi `e_`e'' `wexp', inflate(x2 i.f1) exposure(months) `vce' `TOL' nolog
            fitpost
            tedge_margins `e' "`wsum'" ""
            tmi_xcheck ame pm_f1 cme_x1_x2
            global T_ETERMS "`e_`e'' x2 i.f1"
            tmi_setup zi logit "`wvar'" months
            tmi_edge `e' "" n "`wsum'"
            if "`e'" == "t24" tturn tp_x6 x6 yzi:x6 yzi:c.x6#c.x6
        }
    }
}

tsave "`refdir'/stata_terms_zi.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
