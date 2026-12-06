* 84_stata_panel_terms.do
*
* The Stata references for Panel Regression with terms (INTERACTIONS_SPEC.md,
* Section 9.2, pipeline 84): pooled OLS, fixed effects, first differences,
* between and random effects on sim_terms_panel with every term kind, every
* product built from the raw data before any transformation (Section 4.1);
* the Mundlak model (correlated random effects) with the unit means of every
* time-varying column, products included, and the assertion that its
* coefficients on the time-varying columns equal the fixed-effects ones; the
* Hausman test; and the panel's edge cases of Section 12 (T20, T21, T26). It
* runs once: its file is a reference file, written without replace, and
* never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\84_stata_panel_terms.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do.
*
* Reads   <datadir>/sim_terms_panel.dta (script 74a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_terms_panel.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 84_stata_panel_terms.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* The model (spec main): y on x1 x2 treat i.f1 i.f2 x3 z c.x1#c.x2 i.f1#c.x2
* i.f1#i.f2 c.treat#c.x1 c.x1#c.z c.x3#c.x3, z time-invariant. Estimators and
* cases ("cluster" and "pw": vce(cluster id); "pw" with [pweight = w], w
* constant within a unit):
*   pool   regress: pool_model, pool_cluster, pool_pw
*   fe     xtreg, fe: fe_model, fe_cluster, fe_pw (z is omitted: it does not
*          vary within units; c.x1#c.z does)
*   fd     first differences: every level column of the model (fvrevar),
*          products included, differenced within units (D.), z left out;
*          regress D.y on them with a constant: fd_model, fd_cluster, fd_pw.
*          Its b and V are then posted into regress of y on the same level
*          terms over the differenced rows (ereturn repost), so that margins
*          works on the level index; the constant, a trend, enters no
*          derivative. The AME and MEM also over every row (ame_all,
*          mem_all), the same b, V and df: Section 4 does not say over which
*          rows; X4 chooses
*   be     xtreg, be: be_model
*   re     xtreg, re sa: re_model, re_cluster
*   cre    the Mundlak model: xtreg, re sa with the unit means of every
*          time-varying level column (products included, never products of
*          means): cre_model, cre_cluster; asserted: its coefficients on the
*          time-varying columns equal fixed effects' within 1e-10. Its
*          margins are Stata's: the unit means are covariates of their own,
*          held at their observed values (dydx() leaves them out); whether
*          the module's margins hold them so is X4's to settle
* Blocks, each case:
*   coef          r(table) and e(V) (cre: b and se, the means as mean:<col>)
*   fit           N, N_clust, df_r (where the model has one)
*   ame ... dif_f1_x2   tmain_margins on the linear prediction; under fe and
*                 fd, dydx() leaves out z, whose own effect is not identified
*                 (effect_not_identified; X1-A); fd has no predictive margins
*                 (panel_no_levels; X1-A); fe's are levels for the average
*                 unit (pmAverageUnit)
*   cme_x1_z, dif_x1_z   the effect of x1 at z's default values, with
*                 noestimcheck (X1-A: margins otherwise calls them not
*                 estimable under fe and fd)
*   tp_x3         the turning point of x3 (tturn)
*   tterm, tvar   Wald tests of each term and each variable with all its
*                 terms (Section 3.9): F on (q, df_r) for pool, fe, fd, be;
*                 chi2 for re (testparm)
*   mundlak       cre: the Wald test of the means, and the largest relative
*                 difference of the time-varying coefficients from fe's
*   hausman       fe_model against re_model: hausman fe re, sigmamore
* The edge case t20 (T20: two time-invariant variables interacted, z and z2,
* with x1 x2 c.x1#c.z) under fe_model and fd_model: coef, fit and ame (x1,
* x2; z and z2 have no identified effect).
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
capture confirm file "`refdir'/stata_terms_panel.dta"
if _rc == 0 {
    display as error "`refdir'/stata_terms_panel.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/84_stata_panel_terms.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
which regress
which xtreg
which hausman
include validation/terms_stata_lib.do

use "$T_DATADIR/sim_terms_panel.dta", clear
xtset id t
global T_FAM panel
global T_LREQ ""
local pmain "`main' z c.x1#c.z"
local pmain_tv "`main' c.x1#c.z"

capture program drop fitpost
program define fitpost
    tempname T V
    quietly ereturn display
    matrix `T' = r(table)
    matrix `V' = e(V)
    tpcoef coef `T' `V'
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    if !missing(e(df_r)) tp fit "" "" "" df_r e(df_r)
end

* fd_post <b> <V>: b and V posted into the current fit (an eclass program:
* ereturn repost may not run outside one)
capture program drop fd_post
program define fd_post, eclass
    args b V
    ereturn repost b = `b' V = `V'
end

* fd_repost <b> <V> <df>: b and V posted into the current fit, with df_r
capture program drop fd_repost
program define fd_repost, eclass
    args b V df
    ereturn repost b = `b' V = `V'
    ereturn scalar df_r = `df'
end

* the margins, turning point and tests of a fit; withz: z's main effect is
* in the model (pool, be, re)
capture program drop pblocks
program define pblocks
    args wsum withz
    tmain_margins "`wsum'" ""
    tmoder z "`wsum'"
    local lo : display %24.17g r(lo)
    local m : display %24.17g r(m)
    local hi : display %24.17g r(hi)
    tmarg cme_x1_z "" margins, dydx(x1) at(z = (`lo' `m' `hi')) noestimcheck
    tmarg dif_x1_z "" margins, dydx(x1) at(z = (`lo' `m' `hi')) contrast(atcontrast(r)) noestimcheck
    tp mod_z "" z at1 value `lo'
    tp mod_z "" z at2 value `m'
    tp mod_z "" z at3 value `hi'
    tturn tp_x3 x3 x3 c.x3#c.x3
    local tl "x1 x2 treat i.f1 i.f2 x3 c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.treat#c.x1 c.x1#c.z c.x3#c.x3"
    if "`withz'" == "1" local tl "`tl' z"
    foreach t of local tl {
        twald tterm "`t'" "`t'"
    }
    local vz = cond("`withz'" == "1", "z c.x1#c.z", "c.x1#c.z")
    twald tvar x1 "x1 c.x1#c.x2 c.treat#c.x1 c.x1#c.z"
    twald tvar x2 "x2 c.x1#c.x2 i.f1#c.x2"
    twald tvar treat "treat c.treat#c.x1"
    twald tvar f1 "i.f1 i.f1#c.x2 i.f1#i.f2"
    twald tvar f2 "i.f2 i.f1#i.f2"
    twald tvar x3 "x3 c.x3#c.x3"
    twald tvar z "`vz'"
end

* ------------------------------------------------- the level columns
* every column of the model but z, as a variable L_j (for first differences
* and the Mundlak means), with its canonical name in local lname_j
quietly regress y `pmain_tv'
local bn : colnames e(b)
local nl 0
foreach b of local bn {
    tcanon `b'
    if "`r(kind)'" != "ok" | "`r(name)'" == "_cons" continue
    local ++nl
    local lname_`nl' "`r(name)'"
    quietly fvrevar `b'
    quietly generate double L_`nl' = `r(varlist)'
    quietly generate double D_`nl' = D.L_`nl'
    quietly bysort id: egen double M_`nl' = mean(L_`nl')
}
sort id t
quietly generate double Dy = D.y
local lvars ""
local dvars ""
local mvars ""
forvalues j = 1/`nl' {
    local lvars "`lvars' L_`j'"
    local dvars "`dvars' D_`j'"
    local mvars "`mvars' M_`j'"
}

* -------------------------------------------------------- the estimators
foreach cs in pool_model pool_cluster pool_pw fe_model fe_cluster fe_pw fd_model fd_cluster fd_pw be_model re_model re_cluster {
    display as text _n "================ main `cs'"
    global T_MODEL = substr("`cs'", 1, strpos("`cs'", "_") - 1)
    global T_CASE `cs'
    global T_SPEC main
    global T_DYDX ""
    global T_NOPM ""
    local est = substr("`cs'", 1, strpos("`cs'", "_") - 1)
    local se = substr("`cs'", strpos("`cs'", "_") + 1, .)
    local wexp ""
    local wsum ""
    if "`se'" == "pw" {
        local wexp "[pweight = w]"
        local wsum "[aweight = w]"
    }
    local vce = cond("`se'" == "model", "", "vce(cluster id)")
    if "`est'" == "pool" {
        regress y `pmain' `wexp', `vce'
        fitpost
        pblocks "`wsum'" 1
    }
    if "`est'" == "fe" {
        xtreg y `pmain' `wexp', fe `vce'
        fitpost
        global T_DYDX "x1 x2 treat x3 f1 f2"
        global T_MDF "df(`=e(df_r)')"
        pblocks "`wsum'" 0
        global T_MDF ""
        if "`se'" == "model" {
            estimates store FE
            matrix BFE = e(b)
        }
    }
    if "`est'" == "fd" {
        regress Dy `dvars' `wexp', `vce'
        tempname BD VD BL VL
        matrix `BD' = e(b)
        matrix `VD' = e(V)
        quietly generate byte fds = e(sample)
        quietly regress y `pmain_tv' if fds `wexp', `vce'
        matrix `BL' = e(b)
        matrix `VL' = e(V)
        matrix `BL' = 0 * `BL'
        matrix `VL' = 0 * `VL'
        * the position of each level column in the levels fit, and of D_j in
        * the differences' fit
        local ln : colnames e(b)
        local kl : word count `ln'
        local pos ""
        forvalues i = 1/`kl' {
            local c : word `i' of `ln'
            tcanon `c'
            local nmi "`r(name)'"
            local src = 0
            if "`nmi'" == "_cons" & "`r(kind)'" == "ok" local src = colsof(`BD')
            else if "`r(kind)'" == "ok" {
                forvalues j = 1/`nl' {
                    if "`lname_`j''" == "`nmi'" local src = colnumb(`BD', "D_`j'")
                }
            }
            local pos "`pos' `src'"
        }
        forvalues i = 1/`kl' {
            local si : word `i' of `pos'
            if `si' == 0 continue
            matrix `BL'[1, `i'] = `BD'[1, `si']
            forvalues j = 1/`kl' {
                local sj : word `j' of `pos'
                if `sj' == 0 continue
                matrix `VL'[`i', `j'] = `VD'[`si', `sj']
            }
        }
        fd_post `BL' `VL'
        fitpost
        global T_DYDX "x1 x2 treat x3 f1 f2"
        global T_NOPM 1
        pblocks "`wsum'" 0
        * the AME and MEM averaged over every row, not only the differenced
        * ones (Section 4 does not say which; both referenced, X4 chooses):
        * the same b and V posted into regress over every row, with the
        * differences' df
        tempname BLs VLs
        matrix `BLs' = e(b)
        matrix `VLs' = e(V)
        local dfs = e(df_r)
        quietly regress y `pmain_tv' `wexp', `vce'
        fd_repost `BLs' `VLs' `dfs'
        tmarg ame_all "" margins, dydx(x1 x2 treat x3 f1 f2)
        tmarg mem_all "" margins, dydx(x1 x2 treat x3 f1 f2) atmeans
        drop fds
    }
    if "`est'" == "be" {
        xtreg y `pmain', be
        fitpost
        * margins after xtreg uses z; the spec's linear analyses use t on
        * the model's df (INTERACTIONS_SPEC.md, Section 3)
        global T_MDF "df(`=e(df_r)')"
        pblocks "" 1
        global T_MDF ""
    }
    if "`est'" == "re" {
        xtreg y `pmain', re sa `vce'
        fitpost
        pblocks "" 1
        if "`se'" == "model" estimates store RE
    }
}

* --------------------------------------------------------------- Mundlak
foreach cs in cre_model cre_cluster {
    display as text _n "================ main `cs'"
    global T_MODEL cre
    global T_CASE `cs'
    global T_SPEC main
    local vce = cond("`cs'" == "cre_model", "", "vce(cluster id)")
    xtreg y `pmain' `mvars', re sa `vce'
    local bn : colnames e(b)
    foreach b of local bn {
        local nm "`b'"
        if substr("`b'", 1, 2) == "M_" {
            local j = substr("`b'", 3, .)
            local nm "mean:`lname_`j''"
        }
        else {
            tcanon `b'
            if "`r(kind)'" == "base" continue
            if "`r(kind)'" == "omit" {
                tp coef "" "`r(name)'" "" omitted 1
                continue
            }
            local nm "`r(name)'"
        }
        tp coef "" "`nm'" "" b _b[`b']
        tp coef "" "`nm'" "" se _se[`b']
    }
    tp fit "" "" "" N e(N)
    if !missing(e(N_clust)) tp fit "" "" "" N_clust e(N_clust)
    global T_DYDX "x1 x2 treat x3 f1 f2 z"
    pblocks "" 1
    global T_DYDX ""
    * the MEM's values of the Mundlak means, named as their coefficients
    forvalues j = 1/`nl' {
        frame T: quietly replace term = "mean:`lname_`j''" if block == "mem_at" & term == "M_`j'" & model == "cre" & case == "`cs'"
    }
    quietly test `mvars'
    tp mundlak "" "_all" "" stat r(chi2)
    tp mundlak "" "_all" "" df r(df)
    tp mundlak "" "_all" "" p r(p)
    * the Mundlak coefficients on the time-varying columns against fixed
    * effects' (CRE equals FE: Section 4; asserted within 1e-10)
    local dmax 0
    forvalues j = 1/`nl' {
        local c "`lname_`j''"
        local cf = colnumb(BFE, "`c'")
        if missing(`cf') continue
        local bf = BFE[1, `cf']
        local bc = _b[`c']
        local d = abs(`bc' - `bf') / max(abs(`bf'), 1e-300)
        if `d' > `dmax' local dmax = `d'
    }
    display as result "  Mundlak against fixed effects: largest relative difference " %9.3e `dmax'
    assert `dmax' < 1e-10
    tp x_mundlak_fe "" "" "" maxrel `dmax'
}

* --------------------------------------------------------------- Hausman
global T_MODEL fe
global T_CASE fe_model
global T_SPEC main
hausman FE RE, sigmamore
tp hausman "" "" "" stat r(chi2)
tp hausman "" "" "" df r(df)
tp hausman "" "" "" p r(p)

* ------------------------------------------------------------- edge T20
local e_t20 "x1 x2 z z2 c.z#c.z2 c.x1#c.z"
foreach cs in fe_model fd_model {
    display as text _n "================ t20 `cs'"
    global T_MODEL = substr("`cs'", 1, 2)
    global T_CASE `cs'
    global T_SPEC t20
    if "`cs'" == "fe_model" {
        xtreg y `e_t20', fe
        fitpost
        tmarg ame "" margins, dydx(x1 x2)
    }
    else {
        quietly generate double Dx1 = D.x1
        quietly generate double Dx2 = D.x2
        * z does not vary within units: D.(x1 z) = z D.x1
        quietly generate double Dx1z = z * D.x1
        regress Dy Dx1 Dx2 Dx1z
        tempname BD VD BL VL
        matrix `BD' = e(b)
        matrix `VD' = e(V)
        quietly generate byte fds = e(sample)
        quietly regress y x1 x2 c.x1#c.z if fds
        matrix `BL' = `BD'
        matrix `VL' = `VD'
        local ln : colfullnames e(b)
        matrix colnames `BL' = `ln'
        matrix colnames `VL' = `ln'
        matrix rownames `VL' = `ln'
        fd_post `BL' `VL'
        fitpost
        * z, z2 and z#z2 do not vary within units: omitted
        tp coef "" z "" omitted 1
        tp coef "" z2 "" omitted 1
        tp coef "" c.z#c.z2 "" omitted 1
        tmarg ame "" margins, dydx(x1 x2)
        drop fds Dx1 Dx2 Dx1z
    }
}

tsave "`refdir'/stata_terms_panel.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
