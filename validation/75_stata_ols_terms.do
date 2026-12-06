* 75_stata_ols_terms.do
*
* The Stata references for Linear Regression with terms (INTERACTIONS_SPEC.md,
* Section 9.2, pipeline 75): regress on sim_terms_ols with every term kind,
* under every SE type of the analysis, unweighted and with [pweight = w]; and
* the edge cases of Section 12 that have a numeric result. It runs once: its
* file is a reference file, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\75_stata_ols_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do.
*
* Reads   <datadir>/sim_terms_ols.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_ols.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 75_stata_ols_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR is
*         set
*
* The main model (spec main): y on x1 x2 treat i.f1 i.f2 x3 c.x1#c.x2
* i.f1#c.x2 i.f1#i.f2 c.treat#c.x1 c.x3#c.x3: a covariate product, a factor x
* covariate product, a factor x factor product, a product with a 0/1
* covariate and a square. Cases (the analysis's SE types, Stata's regress):
*   classical   vce(ols)
*   hc1         vce(robust)
*   hc3         vce(hc3)
*   cluster     vce(cluster cluster_id)
*   pw_hc1      [pweight = w], vce(robust)
*   pw_cluster  [pweight = w], vce(cluster cluster_id)
* Blocks, each case (the long form of terms_stata_lib.do):
*   coef         r(table) and e(V)
*   fit          N, N_clust, df_r, rank
*   ame          margins, dydx(*)
*   mem, mem_at  margins, dydx(*) atmeans; r(at)
*   x_mem_lincom the MEM of x3 by lincom, a reported cross-check of margins'
*                numerical derivative (not judged)
*   pm_f1, pm_f2 margins f1; margins f2
*   mod_x2       the default moderator values of x2 (Section 3.6): the mean
*                and one SD either side, from summarize (with [aw = w] when
*                weighted), over the estimation sample
*   cme_x1_x2    margins, dydx(x1) at(x2 = (the defaults))
*   cmeu_x1_x2   margins, dydx(x1) at(x2 = (-1 0.5 2 9)); 9 lies outside the
*                data (T23)
*   cme_x1_treat margins, dydx(x1) at(treat = (0 1)), a two-valued
*                moderator (T22)
*   cme_x2_f1    margins f1, dydx(x2), a factor moderator
*   cme_f1_f2    margins f2, dydx(f1), a factor focal variable with a factor
*                moderator (T04)
*   cme_f1_x2    margins, dydx(f1) at(x2 = (the defaults))
*   dif_<...>    each of the six above as differences from the first value
*                (Section 3.7): contrast(atcontrast(r)) for at() values,
*                margins r.<factor> for a factor moderator
*   tp_x3        nlcom (-_b[x3] / (2 _b[c.x3#c.x3])), the turning point
*                (tturn), with its kind (maximum or minimum)
*   tterm, tvar  testparm on each term's columns, and on each variable with
*                every term containing it (Section 3.9): F on (q, df_r)
* The edge cases (Section 12), each under classical and cluster (T08 under
* pw_hc1 and pw_cluster), with coef, fit and ame (margins, dydx(*)), and:
*   t01   x1 i.f1 c.x1#c.x2 (a product without x2's main effect), also
*         cme_x1_x2
*   t01f  x1 x2 i.f1#c.x2 (a factor only in a product, its main effect
*         missing; with x2 in the model Stata drops the first level, as the
*         module codes it, Section 2.3)
*   t02   x1 treat c.treat#c.treat (a 0/1 covariate squared: omitted)
*   t03   x1 i.f1 i.f3 i.f1#i.f3 (an empty cell, f1 = High and f3 = Yes):
*         ame and pm_f1 with noestimcheck (the empty cell's coefficient taken
*         as 0), and margins' own estimability flags as behavior (est_*)
*   t05   x1 i.g50 i.g50#c.x1 (a 50-level factor x covariate: 49 products)
*   t06   x2 big1 c.big1#c.x2 (big1 = 1e8 x1 inside a product)
*   t07   x1 x2 x4 c.x1#c.x2 c.x4#c.x2 c.x5#c.x2 (x4 nearly collinear with
*         x1; c.x5#c.x2 = 2 c.x1#c.x2 exactly: omitted)
*   t08   x1 w c.x1#c.w, weighted by w (the weight variable in a product)
*   t12   x1 x2m c.x1#c.x2m (x2m missing in 100 rows: listwise deletion;
*         T13 and T14, an infinite value, are the same rows)
*   t24   x1 x6 c.x6#c.x6 (a square without curvature), also tp_x6
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
* script 74a's data: in the same folder when RAIDERMETRICS_REF_DIR is set
global T_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_terms_ols.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_ols.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/75_stata_ols_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
which regress
include validation/terms_stata_lib.do

use "$T_DATADIR/sim_terms_ols.dta", clear
global T_FAM linear
global T_MODEL ols

* fit and the blocks every fit posts
capture program drop fitpost
program define fitpost
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V'
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    tp fit "" "" "" df_r e(df_r)
end

* the main model's blocks, after its fit; wsum the [aw = w] of summarize
capture program drop mainblocks
program define mainblocks
    args wsum
    tmarg ame "" margins, dydx(*)
    tmarg mem "" margins, dydx(*) atmeans
    * r(at) again: posting the table (tcanon, r-class) cleared r()
    quietly margins, dydx(*) atmeans
    tempname AT
    matrix `AT' = r(at)
    local an : colnames `AT'
    forvalues j = 1/`=colsof(`AT')' {
        local a : word `j' of `an'
        tcanon `a'
        tp mem_at "" "`r(name)'" "" at `AT'[1,`j']
    }
    * cross-check, reported (x_): the MEM of x3 as the linear combination
    * it is in a linear model, b3 + 2 b33 mean(x3), by lincom: exact, where
    * margins differentiates numerically
    quietly summarize x3 if e(sample) `wsum'
    tempname mx3
    scalar `mx3' = r(mean)
    quietly lincom _b[x3] + 2 * _b[c.x3#c.x3] * `mx3'
    tp x_mem_lincom "" x3 "" b r(estimate)
    tmarg pm_f1 "" margins f1
    tmarg pm_f2 "" margins f2
    tmoder x2 "`wsum'"
    local lo : display %24.17g r(lo)
    local m : display %24.17g r(m)
    local hi : display %24.17g r(hi)
    tp mod_x2 "" x2 at1 value `lo'
    tp mod_x2 "" x2 at2 value `m'
    tp mod_x2 "" x2 at3 value `hi'
    local dv "`lo' `m' `hi'"
    tmarg cme_x1_x2 "" margins, dydx(x1) at(x2 = (`dv'))
    tmarg dif_x1_x2 "" margins, dydx(x1) at(x2 = (`dv')) contrast(atcontrast(r))
    tmarg cmeu_x1_x2 "" margins, dydx(x1) at(x2 = (-1 0.5 2 9))
    tmarg difu_x1_x2 "" margins, dydx(x1) at(x2 = (-1 0.5 2 9)) contrast(atcontrast(r))
    tmarg cme_x1_treat "" margins, dydx(x1) at(treat = (0 1))
    tmarg dif_x1_treat "" margins, dydx(x1) at(treat = (0 1)) contrast(atcontrast(r))
    tmarg cme_x2_f1 "" margins f1, dydx(x2)
    tmarg dif_x2_f1 "" margins r.f1, dydx(x2)
    tmarg cme_f1_f2 "" margins f2, dydx(f1)
    tmarg dif_f1_f2 "" margins r.f2, dydx(f1)
    tmarg cme_f1_x2 "" margins, dydx(f1) at(x2 = (`dv'))
    tmarg dif_f1_x2 "" margins, dydx(f1) at(x2 = (`dv')) contrast(atcontrast(r))
    tturn tp_x3 x3 x3 c.x3#c.x3
    foreach t in x1 x2 treat i.f1 i.f2 x3 c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.treat#c.x1 c.x3#c.x3 {
        quietly testparm `t'
        ttest tterm "`t'" r(F) r(df) r(p) r(df_r)
    }
    local vx1 "x1 c.x1#c.x2 c.treat#c.x1"
    local vx2 "x2 c.x1#c.x2 i.f1#c.x2"
    local vtreat "treat c.treat#c.x1"
    local vf1 "i.f1 i.f1#c.x2 i.f1#i.f2"
    local vf2 "i.f2 i.f1#i.f2"
    local vx3 "x3 c.x3#c.x3"
    foreach v in x1 x2 treat f1 f2 x3 {
        quietly testparm `v`v''
        ttest tvar "`v'" r(F) r(df) r(p) r(df_r)
    }
end

local main "x1 x2 treat i.f1 i.f2 x3 c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.treat#c.x1 c.x3#c.x3"
foreach cs in classical hc1 hc3 cluster pw_hc1 pw_cluster {
    display as text _n "================ main `cs'"
    global T_CASE `cs'
    global T_SPEC main
    local wexp ""
    local wsum ""
    if substr("`cs'", 1, 3) == "pw_" {
        local wexp "[pweight = w]"
        local wsum "[aweight = w]"
    }
    local vce "vce(ols)"
    if inlist("`cs'", "hc1", "pw_hc1") local vce "vce(robust)"
    if "`cs'" == "hc3" local vce "vce(hc3)"
    if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
    regress y `main' `wexp', `vce'
    fitpost
    mainblocks "`wsum'"
}

* the edge cases
local e_t01 "x1 i.f1 c.x1#c.x2"
local e_t01f "x1 x2 i.f1#c.x2"
local e_t02 "x1 treat c.treat#c.treat"
local e_t03 "x1 i.f1 i.f3 i.f1#i.f3"
local e_t05 "x1 i.g50 i.g50#c.x1"
local e_t06 "x2 big1 c.big1#c.x2"
local e_t07 "x1 x2 x4 c.x1#c.x2 c.x4#c.x2 c.x5#c.x2"
local e_t08 "x1 w c.x1#c.w"
local e_t12 "x1 x2m c.x1#c.x2m"
local e_t24 "x1 x6 c.x6#c.x6"
foreach e in t01 t01f t02 t03 t05 t06 t07 t08 t12 t24 {
    local cases "classical cluster"
    if "`e'" == "t08" local cases "pw_hc1 pw_cluster"
    foreach cs of local cases {
        display as text _n "================ `e' `cs'"
        global T_CASE `cs'
        global T_SPEC `e'
        local wexp ""
        local wsum ""
        if substr("`cs'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wsum "[aweight = w]"
        }
        local vce "vce(ols)"
        if "`cs'" == "pw_hc1" local vce "vce(robust)"
        if inlist("`cs'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
        regress y `e_`e'' `wexp', `vce'
        fitpost
        if "`e'" == "t03" {
            tmarg_both ame "" margins, dydx(*)
            tmarg_both pm_f1 "" margins f1,
        }
        else tmarg ame "" margins, dydx(*)
        if "`e'" == "t01" {
            tmoder x2 "`wsum'"
            local lo : display %24.17g r(lo)
            local m : display %24.17g r(m)
            local hi : display %24.17g r(hi)
            tmarg cme_x1_x2 "" margins, dydx(x1) at(x2 = (`lo' `m' `hi'))
        }
        if "`e'" == "t24" {
            tturn tp_x6 x6 x6 c.x6#c.x6
        }
    }
}

tsave "`refdir'/stata_terms_ols.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
