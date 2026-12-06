* 95_stata_zi_infl_terms.do
*
* The Stata references for terms in the inflation equation of the
* zero-inflated count models (EXTENSIONS_SPEC.md, Section 7.1, pipeline 95):
* zip and zinb on sim_terms_zi (script 74a) with products, squares and
* transformed covariates in inflate(), a covariate's transformation applied
* in both equations (E1), and an inflation-only variable (E2), under every SE
* type of the analysis, unweighted and with [pweight = w]; the probit link on
* one case; and the edge rows of Section 8.3 that have a numeric result. It
* runs once: its file is a reference file, written without replace, and
* never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\95_stata_zi_infl_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do,
* terms_stata_mata.do and terms_stata_mi.do (the margins in Mata), included
* unchanged; this file redefines terms_stata_mi.do's Mata function tmi_stat()
* for its own run only, so that the zero-inflated statistic takes the probit
* link too (the shared file's assumes the logit link).
*
* Reads   <datadir>/sim_terms_zi.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_zi_infl_terms.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 95_stata_zi_infl_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* Every fit at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14),
* exposure(months), logit inflation unless the case says probit; an LR
* test's failed refit is tried once more from the full fit's estimates
* (t95_tlr). The
* generated transformed covariates (E1; EXTENSIONS_SPEC.md, Section 7.2):
* lninc = ln(income), ihsw = asinh(wealth), lnhrs = ln(hours), the same
* column in both equations. Specs (count equation / inflation equation):
*   infl_prod  x1 x2 i.f1 / x1 x2 c.x1#c.x2 i.f1
*   infl_fxc   x1 x2 i.f1 / x2 i.f1 i.f1#c.x2
*   infl_fxf   x1 x2 i.f1 / x2 i.f1 i.f2 i.f1#i.f2
*   infl_sq    x1 x2 i.f1 / x1 c.x1#c.x1 x2 i.f1
*   e1         x1 ihsw lninc i.f1 / ihsw lninc lnhrs x2 (lnhrs and x2
*              inflation-only; Stage A, 2026-11-27: with i.f1 in the
*              inflation equation, zinb stopped on a ridge below the
*              interior maximum in the weighted cases, so f1 left it)
*   diff       x1 x2 c.x1#c.x2 i.f1 / x2 c.x2#c.x2 x3 i.f1 (x3 inflation-only)
* each for zip and zinb under oim, robust, cluster, pw_robust, pw_cluster;
* infl_prod also with the probit link under oim (case oim_probit). Blocks:
*   coef, fit, ratio   as do-file 81 (both equations and lnalpha)
*   ame, mem           every covariate (by its base variable: income for
*                      lninc) and every non-reference factor level of either
*                      equation, on E(y) = (1 - pi) mu, at the data and at the
*                      means, in Mata (terms_stata_mi.do): margins is wrong
*                      for a generated variable in inflate() (Y0, A2) and its
*                      numerical dydx() is about 1e-8 off (X1-F)
*   mem_at             the weighted means of the base covariates and the
*                      factor levels' weighted shares over e(sample)
*   pm_<f>             each factor's predictive margins
*   cme_/dif_          the conditional effects of a product and their
*                      differences: infl_prod and diff cme_x1_x2 (x2's
*                      default values, mod_x2); infl_fxc cme_x2_f1; infl_fxf
*                      cme_f1_f2
*   tterm              every term of the count equation (term) and of the
*                      inflation equation (inflate:<term>), its main effects
*                      included (E4): LR under oim (tlr, by constraints),
*                      Wald otherwise (twald)
*   tvar               every variable (a transformed covariate by its base),
*                      its columns in both equations (an inflation-only
*                      variable's in the inflation equation: E2)
*   x_<block>          margins' own results where margins applies (no
*                      generated variable), reported, not judged
*   beh_retry          every LR test whose refit was retried from the full
*                      fit's estimates (t95_tlr), reported, not judged
* The edge rows (Section 8.3), zip and zinb under oim and cluster, with coef,
* fit and ame (Mata):
*   y02  x1 x2 i.f1 / x2 i.f1 i.f2 i.f1#i.f2 on the rows without f1 = 3 and
*        f2 = 3 (an empty inflation cell), also pm_f1 and pm_f2, and
*        margins' estimability flags without noestimcheck (est_ame,
*        est_pm_f1, reported)
*   y03  x1 x2 i.f1 / x2 c.x1#c.x2 i.f1 (a product without its main effect
*        x1 in the inflation equation)
*   y06  x1 x2 i.f1 / treat c.treat#c.treat x2 i.f1 (the square of a 0/1
*        covariate, collinear with it)
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
global T_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_zi_infl_terms.dta"
if _rc == 0 {
    display as error "`refdir'/stata_zi_infl_terms.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/95_stata_zi_infl_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
which zip
which zinb
include validation/terms_stata_lib.do
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do

* tmi_stat for this run: the zero-inflated statistic with either link
* (tmi_F, tmi_f and tmi_fp follow TMlink); the other models as in the
* shared file
mata:
mata drop tmi_stat()
void tmi_stat(string scalar stat, real matrix H, real colvector m, real matrix G, real matrix GG)
{
    external string scalar TMmodel
    real scalar n, q, j
    real colvector mu, F, f, fp
    n = rows(H)
    q = cols(H)
    G = J(n, q, 0)
    GG = J(n, q * q, 0)
    if (TMmodel == "mnp") {
        tmi_mnp(strtoreal(stat), H, m, G, GG)
        return
    }
    if (TMmodel == "zi") {
        mu = exp(H[., 1])
        F = tmi_F(H[., 2])
        f = tmi_f(H[., 2])
        fp = tmi_fp(H[., 2])
        m = (1 :- F) :* mu
        G[., 1] = m
        G[., 2] = -f :* mu
        GG[., 1] = m
        GG[., 2] = -f :* mu
        GG[., 3] = -f :* mu
        GG[., 4] = -fp :* mu
        return
    }
    j = strtoreal(stat)
    m = J(n, 1, 0)
    if (j <= q) {
        m = m - tmi_F(H[., j])
        G[., j] = -tmi_f(H[., j])
        GG[., (j - 1) * q + j] = -tmi_fp(H[., j])
    }
    if (j >= 2) {
        m = m + tmi_F(H[., j - 1])
        G[., j - 1] = tmi_f(H[., j - 1])
        GG[., (j - 2) * q + j - 1] = tmi_fp(H[., j - 1])
    }
    else m = m :+ 1
}
end

local tvmap "lninc:income:log ihsw:wealth:ihs lnhrs:hours:log"
global T_MIVARS "income wealth hours"
global T_TVMAP "`tvmap'"

use "$T_DATADIR/sim_terms_zi.dta", clear
quietly generate double lninc = ln(income)
quietly generate double ihsw = asinh(wealth)
quietly generate double lnhrs = ln(hours)
global T_FAM zi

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

* t95_base <name>: r(base), the base variable of a covariate column name
* (lninc -> income through the map; any other name itself)
capture program drop t95_base
program define t95_base, rclass
    args nm
    local out "`nm'"
    foreach m of global T_TVMAP {
        tokenize "`m'", parse(":")
        if "`1'" == "`nm'" local out "`3'"
    }
    return local base "`out'"
end

* t95_parts <terms>: r(covs), the base covariates, and r(facs), the factors,
* of a term list
capture program drop t95_parts
program define t95_parts, rclass
    args terms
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
            t95_base `v'
            local b "`r(base)'"
            local covs : list covs | b
        }
    }
    return local covs "`covs'"
    return local facs "`facs'"
end

* t95_vterms <var> <terms>: r(terms), the terms of a list that contain the
* variable (a base covariate, through its generated column, or a factor)
capture program drop t95_vterms
program define t95_vterms, rclass
    args v terms
    local out ""
    foreach t of local terms {
        local hit 0
        local parts = subinstr("`t'", "#", " ", .)
        foreach p of local parts {
            local u = "`p'"
            if substr("`u'", 1, 2) == "i." | substr("`u'", 1, 2) == "c." local u = substr("`u'", 3, .)
            t95_base `u'
            if "`r(base)'" == "`v'" local hit 1
        }
        if `hit' local out "`out' `t'"
    }
    return local terms = trim("`out'")
end

* t95_margins <covs> <facs> <wsum> <cme>: the Mata blocks ame, mem and pm_<f>
* (each non-reference level against level 1, the first level present), the
* weighted means and shares mem_at, and the spec's conditional effects
capture program drop t95_margins
program define t95_margins
    args covs facs wsum cme
    foreach mode in data means {
        local it ""
        local nm ""
        foreach v of local covs {
            local it "`it';cov|`v'|`mode'|-"
            local nm "`nm' `v'|"
        }
        foreach f of local facs {
            quietly levelsof `f' if e(sample), local(lv)
            local ref : word 1 of `lv'
            foreach l of local lv {
                if `l' == `ref' continue
                local it "`it';dc|`f'=`l'=`ref'|`mode'|-"
                local nm "`nm' `l'.`f'|"
            }
        }
        local blk = cond("`mode'" == "data", "ame", "mem")
        tmi_block `blk' "" n "`it'" "`nm'"
    }
    foreach v of local covs {
        quietly summarize `v' if e(sample) `wsum'
        tp mem_at "" "`v'" "" at r(mean)
    }
    foreach f of local facs {
        quietly levelsof `f' if e(sample), local(lv)
        local it ""
        local nm ""
        foreach l of local lv {
            tempvar ind
            quietly generate double `ind' = (`f' == `l')
            quietly summarize `ind' if e(sample) `wsum'
            tp mem_at "" "`l'.`f'" "" at r(mean)
            drop `ind'
            local it "`it';pm|`f'=`l'|data|-"
            local nm "`nm' `l'.`f'|"
        }
        tmi_block pm_`f' "" n "`it'" "`nm'"
    }
    if "`cme'" == "cme_x1_x2" {
        tmoder x2 "`wsum'"
        local lo = trim(string(r(lo), "%24.17g"))
        local m = trim(string(r(m), "%24.17g"))
        local hi = trim(string(r(hi), "%24.17g"))
        tp mod_x2 "" x2 at1 value `lo'
        tp mod_x2 "" x2 at2 value `m'
        tp mod_x2 "" x2 at3 value `hi'
        local it ";cov|x1|data|x2=`lo';cov|x1|data|x2=`m';cov|x1|data|x2=`hi'"
        tmi_block cme_x1_x2 "" n "`it'" "x1|at1 x1|at2 x1|at3"
        tmi_block dif_x1_x2 "" n "`it'" "x1|at2vs1 x1|at3vs1" contrast
    }
    if "`cme'" == "cme_x2_f1" {
        local it ";cov|x2|data|f1=1;cov|x2|data|f1=2;cov|x2|data|f1=3"
        tmi_block cme_x2_f1 "" n "`it'" "x2|1.f1 x2|2.f1 x2|3.f1"
        tmi_block dif_x2_f1 "" n "`it'" "x2|2vs1.f1 x2|3vs1.f1" contrast
    }
    if "`cme'" == "cme_f1_f2" {
        local it ";dc|f1=2=1|data|f2=1;dc|f1=2=1|data|f2=2;dc|f1=2=1|data|f2=3/;dc|f1=3=1|data|f2=1;dc|f1=3=1|data|f2=2;dc|f1=3=1|data|f2=3"
        tmi_block cme_f1_f2 "" n "`it'" "2.f1|1.f2 2.f1|2.f2 2.f1|3.f2 3.f1|1.f2 3.f1|2.f2 3.f1|3.f2"
        tmi_block dif_f1_f2 "" n "`it'" "2.f1|2vs1.f2 2.f1|3vs1.f2 3.f1|2vs1.f2 3.f1|3vs1.f2" contrast
    }
end

* t95_tlr <block> <name> <terms> <fitcmd>: terms_stata_lib.do's tlr (the LR
* test by constraints, in the equations of T_LREQ), with one change: a
* constrained refit that ends with an error, or without convergence, is
* tried once more from the full fit's estimates (from(), the constraints
* applied), at the same tolerances and iteration limit, before its return
* code is posted (quantity rc). Every retried test is marked in block
* beh_retry (term the test's name, col its block, tterm or tvar): quantity
* first_rc, the first refit's return code, and retry_rc, the retry's (0 when
* it converged), reported, not judged (the owner, C-2, 2026-11-27: Y3a shows
* that the module's own refit reaches the same interior maximum in each
* test whose retry converged). In Stage A (2026-11-27) the refit of spec
* infl_fxf (zinb, oim) without x2 in both equations climbed from zinb's
* default start toward a ridge (the inflation coefficients of f1 = 3 near
* -19 and +18 to +20) and stopped there with r(430) at ll -2131.229, below
* the interior maximum the R reference reaches, -2131.139 (converged,
* largest inflation coefficient 2.7, the equilibrated information's
* condition number 1.6e3): zinb's silent stop on a ridge below the maximum
* (COUNT_SPEC.md, ZD7). The refit without the inflation x2 alone has no
* maximum (those coefficients diverge from any start) and stays unavailable
capture program drop t95_tlr
program define t95_tlr
    args block name terms fitcmd
    tempname llf bf
    scalar `llf' = e(ll)
    matrix `bf' = e(b)
    estimates store TLR_FULL
    local clist ""
    local q 0
    local eqs "$T_LREQ"
    foreach eq of local eqs {
        tcols "`terms'" "`eq'"
        foreach c in `r(cols)' {
            local ++q
            constraint define `=1500 + `q'' `c' = 0
            local clist "`clist' `=1500 + `q''"
        }
    }
    capture noisily `fitcmd' constraints(`clist')
    local rc = _rc
    if `rc' == 0 & e(converged) != 1 local rc 430
    if `rc' != 0 {
        display as text "t95_tlr: `name' refitted from the full fit's estimates after rc `rc'"
        local rc1 `rc'
        capture noisily `fitcmd' constraints(`clist') from(`bf')
        local rc = _rc
        if `rc' == 0 & e(converged) != 1 local rc 430
        tp beh_retry "" "`name'" "`block'" first_rc `rc1'
        tp beh_retry "" "`name'" "`block'" retry_rc `rc'
    }
    if `rc' == 0 {
        tempname lr pv
        scalar `lr' = 2 * (`llf' - e(ll))
        scalar `pv' = chi2tail(`q', `lr')
        tp `block' "" "`name'" "" stat `lr'
        tp `block' "" "`name'" "" df `q'
        tp `block' "" "`name'" "" p `pv'
    }
    else tp `block' "" "`name'" "" rc `rc'
    forvalues k = 1/`q' {
        constraint drop `=1500 + `k''
    }
    estimates restore TLR_FULL
    estimates drop TLR_FULL
end

* t95_tests <lr> <fitcmd> <cterms> <zterms> <vars>: tterm (the count
* equation's terms by name, the inflation equation's as inflate:<term>) and
* tvar (each variable, its columns in both equations)
capture program drop t95_tests
program define t95_tests
    args lr fitcmd cterms zterms vars
    global T_LREQ "yzi"
    foreach t of local cterms {
        if "`lr'" == "lr" t95_tlr tterm "`t'" "`t'" `"`fitcmd'"'
        else twald tterm "`t'" "`t'"
    }
    global T_LREQ "inflate"
    foreach t of local zterms {
        if "`lr'" == "lr" t95_tlr tterm "inflate:`t'" "`t'" `"`fitcmd'"'
        else twald tterm "inflate:`t'" "`t'"
    }
    global T_LREQ "yzi inflate"
    foreach v of local vars {
        t95_vterms `v' "`cterms' `zterms'"
        local vt "`r(terms)'"
        local vt : list uniq vt
        if "`lr'" == "lr" t95_tlr tvar "`v'" "`vt'" `"`fitcmd'"'
        else twald tvar "`v'" "`vt'"
    }
    global T_LREQ ""
end

* t95_case <cs>: the case's weight expressions and vce, through c_local
capture program drop t95_case
program define t95_case
    args cs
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
    c_local wexp "`wexp'"
    c_local wsum "`wsum'"
    c_local wvar "`wvar'"
    c_local vce "`vce'"
end

local specs "infl_prod infl_fxc infl_fxf infl_sq e1 diff"
local c_infl_prod "x1 x2 i.f1"
local z_infl_prod "x1 x2 c.x1#c.x2 i.f1"
local m_infl_prod "cme_x1_x2"
local c_infl_fxc "x1 x2 i.f1"
local z_infl_fxc "x2 i.f1 i.f1#c.x2"
local m_infl_fxc "cme_x2_f1"
local c_infl_fxf "x1 x2 i.f1"
local z_infl_fxf "x2 i.f1 i.f2 i.f1#i.f2"
local m_infl_fxf "cme_f1_f2"
local c_infl_sq "x1 x2 i.f1"
local z_infl_sq "x1 c.x1#c.x1 x2 i.f1"
local m_infl_sq ""
local c_e1 "x1 ihsw lninc i.f1"
local z_e1 "ihsw lninc lnhrs x2"
local m_e1 ""
local c_diff "x1 x2 c.x1#c.x2 i.f1"
local z_diff "x2 c.x2#c.x2 x3 i.f1"
local m_diff "cme_x1_x2"
local edges "y02 y03 y06"
local c_y02 "x1 x2 i.f1"
local z_y02 "x2 i.f1 i.f2 i.f1#i.f2"
local c_y03 "x1 x2 i.f1"
local z_y03 "x2 c.x1#c.x2 i.f1"
local c_y06 "x1 x2 i.f1"
local z_y06 "treat c.treat#c.treat x2 i.f1"

foreach model in zip zinb {
    global T_MODEL `model'
    foreach s of local specs {
        local cases "oim robust cluster pw_robust pw_cluster"
        if "`s'" == "infl_prod" local cases "`cases' oim_probit"
        foreach cs of local cases {
            display as text _n "================ `model' `s' `cs'"
            global T_CASE `cs'
            global T_SPEC `s'
            local link = cond("`cs'" == "oim_probit", "probit", "logit")
            local lk = cond("`link'" == "probit", "probit", "")
            t95_case `=cond("`cs'" == "oim_probit", "oim", "`cs'")'
            local fitcmd "`model' yzi `c_`s'' `wexp', inflate(`z_`s'') exposure(months) `vce' `TOL' nolog `lk'"
            `fitcmd'
            fitpost
            t95_parts "`c_`s'' `z_`s''"
            local covs "`r(covs)'"
            local facs "`r(facs)'"
            * margins' own results (reported) where no generated variable is
            * in the model and the link is logit
            if "`s'" != "e1" & "`link'" == "logit" {
                tmarg ame "" margins, dydx(*)
                tmi_xcheck ame
            }
            tmi_setup zi `link' "`wvar'" months
            t95_margins "`covs'" "`facs'" "`wsum'" "`m_`s''"
            local lr = cond(inlist("`cs'", "oim", "oim_probit"), "lr", "wald")
            local vars "`covs' `facs'"
            t95_tests `lr' "`fitcmd'" "`c_`s''" "`z_`s''" "`vars'"
        }
    }
    foreach e of local edges {
        foreach cs in oim cluster {
            display as text _n "================ `model' `e' `cs'"
            global T_CASE `cs'
            global T_SPEC `e'
            t95_case `cs'
            local ifc ""
            if "`e'" == "y02" local ifc "if !(f1 == 3 & f2 == 3)"
            `model' yzi `c_`e'' `ifc', inflate(`z_`e'') exposure(months) `vce' `TOL' nolog
            fitpost
            t95_parts "`c_`e'' `z_`e''"
            local covs "`r(covs)'"
            local facs "`r(facs)'"
            if "`e'" == "y02" {
                tmarg_both ame "" margins, dydx(*)
                tmarg_both pm_f1 "" margins f1
                tmi_xcheck ame pm_f1
            }
            else {
                tmarg ame "" margins, dydx(*)
                tmi_xcheck ame
            }
            tmi_setup zi logit "" months
            local it ""
            local nm ""
            foreach v of local covs {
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
            tmi_block ame "" n "`it'" "`nm'"
            if "`e'" == "y02" {
                foreach f in f1 f2 {
                    quietly levelsof `f' if e(sample), local(lv)
                    local it ""
                    local nm ""
                    foreach l of local lv {
                        local it "`it';pm|`f'=`l'|data|-"
                        local nm "`nm' `l'.`f'|"
                    }
                    tmi_block pm_`f' "" n "`it'" "`nm'"
                }
            }
        }
    }
}

tsave "`refdir'/stata_zi_infl_terms.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
