* 83_stata_intreg_terms.do
*
* The Stata references for Interval Regression with terms
* (INTERACTIONS_SPEC.md, Section 9.2, pipeline 83): intreg on
* sim_terms_interval's bounds (ylo, yhi: a missing bound open, equal bounds a
* point) with every term kind, under every SE type of the analysis,
* unweighted and with [pweight = w], each polished by script 57a's limml; the
* margins on every statistic computed in Mata from the analytic formulas
* (terms_stata_mata.do), as script 64 computes them, since Stata's margins is
* not accurate to 1e-6 on these models (TOBIT_SPEC.md); and the edge cases of
* Section 12 that have a numeric result. It runs once: its file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\83_stata_intreg_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do; shared
* programs: validation/terms_stata_lib.do and terms_stata_mata.do.
*
* Reads   <datadir>/sim_terms_interval.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_intreg.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 83_stata_intreg_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* The fits: intreg at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14),
* then limml from its estimate (intreg's lnsigma is limml's ln sigma) with
* the same weights and vce; asserted: limml converged (standardized gradient
* below 1e-10) and its ll within 1e-10 relative of intreg's. The judged
* estimates are limml's (b, ln sigma; equations yy and lnsigma). The main
* model: the bounds on terms_stata_lib.do's local main. Cases oim, robust,
* cluster, pw_robust, pw_cluster. Blocks, each case:
*   coef          r(table) and e(V) of limml, with its equations
*   fit           N, N_clust, ll
*   ame ... dif_f1_x2   terms_stata_mata.do's tmata_main for each statistic
*                 (eq): xb (the latent mean), and pr, e and ystar at the
*                 limits 0 and 4 the user would enter (TOBIT_SPEC ID8);
*                 mem_at and mod_x2, once
*   tp_x3         the turning point of x3 (tturn on limml's b)
*   tterm, tvar   LR under oim (tlr: intreg with constraints() at the
*                 tolerances above against limml's ll), Wald (twald on
*                 limml's V) otherwise
* The edge cases (Section 12; terms_stata_lib.do's e_<case>), under oim and
* cluster (t08 under pw_robust and pw_cluster), with coef, fit and the AME of
* every statistic (and t01's cme_x1_x2, t03's pm_f1, t24's turning point),
* by the same Mata formulas.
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
capture confirm file "`refdir'/stata_terms_intreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_intreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/83_stata_intreg_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
which intreg
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
include validation/terms_stata_mata.do

use "$T_DATADIR/sim_terms_interval.dta", clear
global T_FAM interval
global T_LREQ ""
* limml's bounds: ylo and yhi as they are (a missing bound open); its
* outcome variable yy is never missing (script 64's y), so that its sample is
* every row
generate double yy = cond(missing(ylo), yhi, ylo)
generate double ta_none = .
generate double tb_none = .

* the Mata engine's inputs from limml's e(b): the identified columns of the
* outcome's equation, b and V restricted to them and ln sigma
capture program drop mata_setup
program define mata_setup
    args wvar
    local bn : colnames e(b)
    local bq : coleq e(b)
    local cols ""
    local idx ""
    local j = 0
    foreach b of local bn {
        local ++j
        local q : word `j' of `bq'
        if inlist("`q'", "lnsigma", "/") | "`b'" == "lnsigma" {
            local is `j'
            continue
        }
        tcanon `b'
        if "`r(kind)'" != "ok" continue
        local cols "`cols' `r(name)'"
        local idx "`idx' `j'"
    }
    local idx "`idx' `is'"
    mata: st_matrix("TMB", st_matrix("e(b)")[1, strtoreal(tokens("`idx'"))])
    mata: st_matrix("TMV", st_matrix("e(V)")[strtoreal(tokens("`idx'")), strtoreal(tokens("`idx'"))])
    tempvar touse
    quietly generate byte `touse' = e(sample)
    local vars "x1 x2 treat x3 f1 f2 f3 g50 x4 x5 x6 w big1 x2m"
    mata: tmata_load("`cols'", "`vars'", "`touse'", "`wvar'", "")
end

* mem_at and mod_x2 for the main model: the weighted means, the shares
capture program drop meanpost
program define meanpost
    args wsum
    foreach v in x1 x2 treat x3 {
        quietly summarize `v' if e(sample) `wsum'
        tp mem_at "" `v' "" at r(mean)
    }
    foreach f in f1 f2 {
        forvalues l = 1/3 {
            tempvar ind
            quietly generate double `ind' = (`f' == `l')
            quietly summarize `ind' if e(sample) `wsum'
            tp mem_at "" `l'.`f' "" at r(mean)
        }
    }
    tmoder x2 "`wsum'"
    tp mod_x2 "" x2 at1 value r(lo)
    tmoder x2 "`wsum'"
    tp mod_x2 "" x2 at2 value r(m)
    tmoder x2 "`wsum'"
    tp mod_x2 "" x2 at3 value r(hi)
end

* the edge cases' margins by the Mata formulas: the AME of every variable of
* the edge's terms (covariates, each factor's non-reference levels), t01's
* cme_x1_x2, t03's pm_f1
capture program drop edgemata
program define edgemata
    args e eq stat a b wsum
    local terms "$T_ETERMS"
    local covs ""
    local facs ""
    local parts = subinstr("`terms'", "#", " ", .)
    foreach p of local parts {
        if substr("`p'", 1, 2) == "i." {
            local v = substr("`p'", 3, .)
            local facs : list facs | v
        }
        else {
            local v = cond(substr("`p'", 1, 2) == "c.", substr("`p'", 3, .), "`p'")
            local covs : list covs | v
        }
    }
    local it ""
    local nm ""
    foreach v of local covs {
        * a covariate whose every column is omitted (T07's x5) has no effect
        local inx 0
        foreach c in $T_MCOLS {
            local cc = subinstr("`c'", "#", " ", .)
            foreach q of local cc {
                if "`q'" == "`v'" | "`q'" == "c.`v'" local inx 1
            }
        }
        if !`inx' {
            tp ame "`eq'" "`v'" "" omitted 1
            continue
        }
        local it "`it';cov|`v'|data|-"
        local nm "`nm' `v'|"
    }
    foreach f of local facs {
        quietly levelsof `f' if e(sample), local(lv)
        local ref : word 1 of `lv'
        foreach l of local lv {
            if `l' == `ref' continue
            local it "`it';dc|`f'=`l'=`ref'|data|-"
            local nm "`nm' `l'.`f'|"
        }
    }
    tmata_block ame "`eq'" `stat' `a' `b' "`it'" "`nm'"
    if "`e'" == "t01" {
        tmoder x2 "`wsum'"
        local lo : display %24.17g r(lo)
        local m : display %24.17g r(m)
        local hi : display %24.17g r(hi)
        local lo = trim("`lo'")
        local m = trim("`m'")
        local hi = trim("`hi'")
        tmata_block cme_x1_x2 "`eq'" `stat' `a' `b' ";cov|x1|data|x2=`lo';cov|x1|data|x2=`m';cov|x1|data|x2=`hi'" "x1|at1 x1|at2 x1|at3"
    }
    if "`e'" == "t03" tmata_block pm_f1 "`eq'" `stat' `a' `b' ";pm|f1=1|data|-;pm|f1=2|data|-;pm|f1=3|data|-" "1.f1| 2.f1| 3.f1|"
end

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
end

global T_MODEL intreg
foreach spec in main `edges' {
    local terms = cond("`spec'" == "main", "`main'", "`e_`spec''")
    global T_ETERMS "`terms'"
    local scases "oim robust cluster pw_robust pw_cluster"
    if "`spec'" != "main" local scases "oim cluster"
    if "`spec'" == "t08" local scases "pw_robust pw_cluster"
    foreach cs of local scases {
        display as text _n "================ intreg `spec' `cs'"
        global T_CASE `cs'
        global T_SPEC `spec'
        local wexp ""
        local wsum ""
        local wvar ""
        if substr("`cs'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wsum "[aweight = w]"
            local wvar "w"
        }
        local vce "vce(oim)"
        if strpos("`cs'", "robust") local vce "vce(robust)"
        if strpos("`cs'", "cluster") local vce "vce(cluster cluster_id)"
        local cmdline "intreg ylo yhi `terms' `wexp', `vce' `TOL'"
        capture noisily `cmdline'
        assert inlist(_rc, 0, 430)
        tempname BC
        matrix `BC' = e(b)
        local cll = e(ll)
        limml yy `terms' `wexp', lo(ylo) hi(yhi) ta(ta_none) tb(tb_none) `vce' tolopts(`TOL') from(`BC')
        display as result "  limml: converged " e(converged) ", standardized gradient " %9.3e e(std_gradient) ", ll against intreg " %9.3e reldif(e(ll), `cll')
        assert e(converged) == 1 & reldif(e(ll), `cll') < 1e-10
        fitpost
        mata_setup "`wvar'"
        local mcols ""
        mata: st_local("mcols", invtokens(TMcol))
        global T_MCOLS "`mcols'"
        foreach st in xb pr e ystar {
            if "`spec'" == "main" tmata_main `st' `st' 0 4 "`wsum'"
            else edgemata `spec' `st' `st' 0 4 "`wsum'"
        }
        if "`spec'" == "main" {
            meanpost "`wsum'"
            tturn tp_x3 x3 x3 c.x3#c.x3
            local lr = cond("`cs'" == "oim", "lr", "wald")
            tmain_tests `lr' "`cmdline'"
        }
        if "`spec'" == "t24" tturn tp_x6 x6 x6 c.x6#c.x6
    }
}

tsave "`refdir'/stata_terms_intreg.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
