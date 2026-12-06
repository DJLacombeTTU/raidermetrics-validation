* 82_stata_limreg_terms.do
*
* The Stata references for Tobit and truncated regression with terms
* (INTERACTIONS_SPEC.md, Section 9.2, pipeline 82): tobit (censored at 0 and
* 4, or at one limit) and truncreg (truncated below at 0) on sim_terms_tobit
* with every term kind, under every SE type of the analysis, unweighted and
* with [pweight = w], each polished by script 57a's limml; the margins on
* every scale computed in Mata from the analytic formulas
* (terms_stata_mata.do), as script 58 computes them, since Stata's margins
* is not accurate to 1e-6 on these models (TOBIT_SPEC.md); and the edge
* cases of Section 12 that have a numeric result. It runs once: its file is
* a reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\82_stata_limreg_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do; shared
* programs: validation/terms_stata_lib.do and terms_stata_mata.do.
*
* Reads   <datadir>/sim_terms_tobit.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_limreg.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 82_stata_limreg_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* The fits: the command at tolerance(1e-14) ltolerance(1e-14)
* nrtolerance(1e-14), then limml from its estimate (ln sigma: 0.5 ln of
* tobit's var(e.), ln of truncreg's sigma) with the same weights and vce;
* asserted: limml converged (standardized gradient below 1e-10) and its ll
* within 1e-10 relative of the command's. The judged estimates are limml's,
* in its parameterization (b, ln sigma; term lnsigma). The main model: the
* outcome on terms_stata_lib.do's local main. Models and cases:
*   tobit      ycens; two_oim, two_robust, two_cluster, two_pw_robust,
*              two_pw_cluster (limits 0 and 4); lower_oim (the lower limit 0
*              only: the rows at 4 are values); upper_oim (4 only)
*   truncated  ytr (the rows with ytr present); lower_oim, lower_robust,
*              lower_cluster, lower_pw_robust, lower_pw_cluster (truncated
*              below at 0)
* Blocks, each case:
*   coef          r(table) and e(V) of limml, with its equations (the
*                 outcome's, lnsigma)
*   fit           N, N_clust, ll
*   ame ... dif_f1_x2   terms_stata_mata.do's tmata_main for each statistic
*                 (eq): xb, pr, e, ystar for the Tobit (pr, e and ystar at
*                 the case's limits), xb, pr, e for the truncated model (at
*                 its truncation limits); mem_at (the weighted means and the
*                 levels' shares) and mod_x2, once
*   tp_x3         the turning point of x3 (tturn on limml's b): one row, the
*                 index's, which every statistic shares (Section 3.8)
*   tterm, tvar   LR under the unweighted oim cases (tlr: the command with
*                 constraints() at the tolerances above against limml's ll),
*                 Wald (twald on limml's V) otherwise
* The edge cases (Section 12; terms_stata_lib.do's e_<case>), tobit two
* limits and truncated, under oim and cluster (t08 under pw_robust and
* pw_cluster), with coef, fit and the AME of every statistic (and t01's
* cme_x1_x2, t03's pm_f1, t24's turning point), by the same Mata formulas;
* an empty cell's coefficient enters as 0 (T03), the formula's value.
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
capture confirm file "`refdir'/stata_terms_limreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_limreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/82_stata_limreg_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
which tobit
which truncreg
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
include validation/terms_stata_mata.do

use "$T_DATADIR/sim_terms_tobit.dta", clear
global T_FAM limreg
global T_LREQ ""
* limml's bounds: Tobit censored at both limits, at one, and the truncated
* sample's points with truncation below at 0
generate double lo_two = cond(ycens <= 0, ., ycens)
generate double hi_two = cond(ycens >= 4, ., ycens)
generate double lo_low = cond(ycens <= 0, ., ycens)
generate double hi_low = ycens
generate double lo_up = ycens
generate double hi_up = cond(ycens >= 4, ., ycens)
generate double lo_tr = ytr
generate double hi_tr = ytr
generate double ta_none = .
generate double tb_none = .
generate double ta_tr = 0

* polish <cmd line> <limml options>: the command, then limml from its
* estimate; leaves limml's e() in place
capture program drop polish
program define polish
    args cmdline lmopts kind
    `cmdline'
    tempname BC
    matrix `BC' = e(b)
    local cll = e(ll)
    local p = colsof(`BC')
    if "`kind'" == "tobit" matrix `BC'[1, `p'] = 0.5 * ln(`BC'[1, `p'])
    else matrix `BC'[1, `p'] = ln(`BC'[1, `p'])
    limml `lmopts' from(`BC')
    display as result "  limml: converged " e(converged) ", standardized gradient " %9.3e e(std_gradient) ", ll against the command " %9.3e reldif(e(ll), `cll')
    assert e(converged) == 1 & reldif(e(ll), `cll') < 1e-10
end

* trlr, cons(<numlist>): truncated regression's restricted fit for tlr's LR
* tests (unweighted, oim): the identified columns of the full fit (global
* T_MCOLS) without those the constraints set to 0, by truncreg (r(430)
* accepted: it only gives the start) polished by limml, whose e(ll) and
* e(converged) tlr reads
capture program drop trlr
program define trlr, eclass
    syntax , cons(numlist)
    local drop ""
    foreach c of local cons {
        constraint get `c'
        local ex `"`r(contents)'"'
        local cn = trim(substr(`"`ex'"', 1, strpos(`"`ex'"', "=") - 1))
        if substr("`cn'", 1, 1) == "[" local cn = substr("`cn'", strpos("`cn'", "]") + 1, .)
        tcanon `cn'
        local drop "`drop' `r(name)'"
    }
    local all "$T_MCOLS"
    local cons_ "_cons"
    local keep : list all - drop
    local keep : list keep - cons_
    * each level marked bn: in an explicit list such as 2.f1 3.f1 Stata
    * would make the lowest listed level the base and drop its column
    local keepbn ""
    foreach k of local keep {
        local parts = subinstr("`k'", "#", " ", .)
        local out ""
        foreach pt of local parts {
            if ustrregexm("`pt'", "^([0-9]+)\.(.+)$") local pt = ustrregexs(1) + "bn." + ustrregexs(2)
            local out = cond("`out'" == "", "`pt'", "`out'#`pt'")
        }
        local keepbn "`keepbn' `out'"
    }
    local keep "`keepbn'"
    display as text "  trlr: dropping `drop'"
    capture noisily truncreg ytr `keep' if !missing(ytr), ll(0) $T_TOL
    if !inlist(_rc, 0, 430) exit _rc
    tempname BC
    matrix `BC' = e(b)
    local p = colsof(`BC')
    matrix `BC'[1, `p'] = ln(`BC'[1, `p'])
    limml ytr `keep' if !missing(ytr), lo(lo_tr) hi(hi_tr) ta(ta_tr) tb(tb_none) tolopts($T_TOL) from(`BC')
    display as result "  trlr: limml converged " e(converged) ", standardized gradient " %9.3e e(std_gradient)
end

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

foreach model in tobit truncated {
    global T_MODEL `model'
    local cases "two_oim two_robust two_cluster two_pw_robust two_pw_cluster lower_oim upper_oim"
    if "`model'" == "truncated" local cases "lower_oim lower_robust lower_cluster lower_pw_robust lower_pw_cluster"
    local stats = cond("`model'" == "tobit", "xb pr e ystar", "xb pr e")
    foreach spec in main `edges' {
        local terms = cond("`spec'" == "main", "`main'", "`e_`spec''")
        global T_ETERMS "`terms'"
        local scases "`cases'"
        if "`spec'" != "main" {
            local scases = cond("`model'" == "tobit", "two_oim two_cluster", "lower_oim lower_cluster")
            if "`spec'" == "t08" local scases = cond("`model'" == "tobit", "two_pw_robust two_pw_cluster", "lower_pw_robust lower_pw_cluster")
        }
        foreach cs of local scases {
            display as text _n "================ `model' `spec' `cs'"
            global T_CASE `cs'
            global T_SPEC `spec'
            local wexp ""
            local wsum ""
            local wvar ""
            if strpos("`cs'", "_pw_") {
                local wexp "[pweight = w]"
                local wsum "[aweight = w]"
                local wvar "w"
            }
            local vce "vce(oim)"
            if strpos("`cs'", "robust") local vce "vce(robust)"
            if strpos("`cs'", "cluster") local vce "vce(cluster cluster_id)"
            local lim = substr("`cs'", 1, strpos("`cs'", "_") - 1)
            if "`model'" == "tobit" {
                local a = cond("`lim'" == "upper", ".", "0")
                local b = cond("`lim'" == "lower", ".", "4")
                local llo = cond("`lim'" == "upper", "", "ll(0)")
                local lup = cond("`lim'" == "lower", "", "ul(4)")
                local cmdline "tobit ycens `terms' `wexp', `llo' `lup' `vce' `TOL'"
                local lmopts "ycens `terms' `wexp', lo(lo_`lim') hi(hi_`lim') ta(ta_none) tb(tb_none) `vce' tolopts(`TOL')"
                if "`lim'" == "lower" local lmopts "ycens `terms' `wexp', lo(lo_low) hi(hi_low) ta(ta_none) tb(tb_none) `vce' tolopts(`TOL')"
                if "`lim'" == "upper" local lmopts "ycens `terms' `wexp', lo(lo_up) hi(hi_up) ta(ta_none) tb(tb_none) `vce' tolopts(`TOL')"
                polish "`cmdline'" "`lmopts'" tobit
            }
            else {
                local a "0"
                local b "."
                local cmdline "truncreg ytr `terms' `wexp', ll(0) `vce' `TOL'"
                local lmopts "ytr `terms' `wexp' if !missing(ytr), lo(lo_tr) hi(hi_tr) ta(ta_tr) tb(tb_none) `vce' tolopts(`TOL')"
                capture noisily `cmdline'
                assert inlist(_rc, 0, 430)
                tempname BC
                matrix `BC' = e(b)
                local cll = e(ll)
                local p = colsof(`BC')
                matrix `BC'[1, `p'] = ln(`BC'[1, `p'])
                limml `lmopts' from(`BC')
                assert e(converged) == 1 & reldif(e(ll), `cll') < 1e-8
            }
            fitpost
            mata_setup "`wvar'"
            local mcols ""
            mata: st_local("mcols", invtokens(TMcol))
            global T_MCOLS "`mcols'"
            foreach st of local stats {
                if "`spec'" == "main" tmata_main `st' `st' `a' `b' "`wsum'"
                else edgemata `spec' `st' `st' `a' `b' "`wsum'"
            }
            if "`spec'" == "main" {
                meanpost "`wsum'"
                tturn tp_x3 x3 x3 c.x3#c.x3
                local lr = cond(strpos("`cs'", "oim") & !strpos("`cs'", "_pw_"), "lr", "wald")
                * truncated: the LR refit by trlr (truncreg with
                * constraints() ends in r(430) at these tolerances)
                local tcmd "`cmdline'"
                if "`model'" == "truncated" {
                    global T_TOL "`TOL'"
                    global T_CONSOPT "cons"
                    * tlr appends cons(...) to the command's options
                    local tcmd "trlr,"
                }
                tmain_tests `lr' "`tcmd'"
                global T_CONSOPT ""
            }
            if "`spec'" == "t24" tturn tp_x6 x6 x6 c.x6#c.x6
        }
    }
}

tsave "`refdir'/stata_terms_limreg.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
