* 92_stata_plot_grids.do
*
* The Stata references for the plot grids (DIAGNOSTICS_SPEC.md, Sections 5.1
* to 5.4 and 11.2; pipeline 92): the margins plot's predictive margins and
* the effect plot's conditional effects on 50-point grids, with their
* delta-method SEs, in every family, model and case of pipeline 85's Part A
* (diag_stata_fits.do), on the terms data with every term kind; and the
* count models' predicted shares, the counts plot's bins. It runs once: its
* file is a reference file, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\92_stata_plot_grids.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do; shared
* programs: validation/terms_stata_lib.do, terms_stata_mata.do,
* terms_stata_mi.do (1.1.0's, unchanged), diag_stata_mata.do (the engine)
* and diag_stata_fits.do (the fits).
*
* Reads   validation/data/sim_terms_<family>.dta (script 74a, committed)
* Writes  <refdir>/stata_diag_grids.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 92_stata_plot_grids.log, to validation/output, or to the
*         same folder when RAIDERMETRICS_REF_DIR is set
*
* The grids (Section 5.1): 50 equally spaced values from the minimum to the
* maximum of the axis variable over the estimation sample, g_k = lo + (k - 1)
* (hi - lo) / 49, posted as block grid (term g01 .. g50, col the axis, x);
* x2's default moderator values (Section 3.6 of INTERACTIONS_SPEC.md: the
* weighted mean and one SD either side) as block mod_x2 (col at1 .. at3).
* Blocks, each scale (eq: "", or out1 .. out4, or the Tobit family's xb, pr,
* e, ystar), b and se, from the Mata engine (diag_stata_mata.do):
*   mp_x1    the predictive margin at x1 = g, averaged over the rows
*   mpm_x1   the same at the means (1.1.0's atmeans convention)
*   mpf_x1   lines by the factor f1: x1 = g and f1 = l (col l.f1)
*   mpz_x1   lines by the covariate x2: x1 = g and x2 at its default values
*            (col at1 .. at3)
*   mp_inc   the predictive margin at income = g (a log covariate on its own
*            scale: lninc and c.lninc#c.x1 recomputed)
*   ep_x1_x2   the effect of x1 at x2 = g (the effect plot, a covariate
*              moderator)
*   ep_x1_inc  the effect of x1 at income = g (a log moderator)
*   ep_f1_x2   the discrete change of f1 = l against level 1 at x2 = g (a
*              focal factor; col l.f1)
*   ep_x2_f1   the effect of x2 at each level of f1 (a factor moderator;
*              term x2, col l.f1)
* Under first differences only the ep_ blocks (no predicted levels, V0-E).
* The count models (Poisson, NB2, ZIP, ZINB), block cnt: for k = 0 .. 20 the
* average over the rows of predict, pr(k) (col pr) and pr(k, .) (col ge),
* weighted with probability weights (b only).
* The bundled-data cases (spec bundled; diag_stata_fits.do's dgbundled: each
* analysis's README example at the model-based SEs and its default SE type):
* blocks grid (the first and second covariates), mp and mpm (the margins
* plot on the first covariate, averaged and at the means), ep (the effect of
* the first covariate across the second's grid), and cnt for the count
* models.
* Cross-checks, reported by 92c and not judged: margins' own mp_x1 and
* ep_x1_x2 (x_mp_x1, x_ep_x1_x2, b and se) where margins can follow the fit
* (not after limml, nor for the multinomial probit).
* Timing (CLAUDE.md, rule 16 from 1.1.0): with the environment variable
* DG_ONLY set to a model's name (ols, logit, ..., mprobit, tobit, pool, ...)
* only that model's first case runs, and the rows go to
* <refdir>/timing_92_<model>.dta instead.
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
global DG_ONLY : env DG_ONLY
local target "`refdir'/stata_diag_grids.dta"
if "$DG_ONLY" != "" local target "`refdir'/timing_92_$DG_ONLY.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
local lname = cond("$DG_ONLY" != "", "92_stata_plot_grids_timing_$DG_ONLY", "92_stata_plot_grids")
log using "`logdir'/`lname'.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
frame T: recast str16 family
include validation/terms_stata_mata.do
include validation/terms_stata_mi.do
include validation/diag_stata_mata.do
include validation/diag_stata_fits.do

* dggrid <var>: the grid's 50 values over e(sample) in the locals g1 .. g50
* of the caller (%21.17g, exact in double), posted as block grid
capture program drop dggrid
program define dggrid
    args v
    quietly summarize `v' if e(sample), meanonly
    tempname lo hi g
    scalar `lo' = r(min)
    scalar `hi' = r(max)
    forvalues k = 1/50 {
        scalar `g' = `lo' + (`k' - 1) * (`hi' - `lo') / 49
        local gs = trim(string(`g', "%21.17g"))
        c_local g`k' "`gs'"
        tp grid "" "g`=string(`k', "%02.0f")'" "`v'" x `g'
    }
end

* dgcnt: the count models' predicted shares, block cnt
capture program drop dgcnt
program define dgcnt
    forvalues k = 0/20 {
        tempvar p q
        quietly predict double `p' if e(sample), pr(`k')
        quietly predict double `q' if e(sample), pr(`k', .)
        quietly summarize `p' if e(sample) $DG_WSUM, meanonly
        tp cnt "" "`k'" pr b r(mean)
        quietly summarize `q' if e(sample) $DG_WSUM, meanonly
        tp cnt "" "`k'" ge b r(mean)
        drop `p' `q'
    }
end

* dg92b: the bundled-data cases (Section 11.2): the margins plot on the
* first covariate, averaged and at the means (blocks mp, mpm), the effect
* plot of the first covariate across the second (ep), the grids (grid), and
* the count models' shares (cnt)
capture program drop dg92b
program define dg92b
    local neq : word count $DG_EQS
    foreach v in $DG_C1 $DG_C2 {
        dggrid `v'
        forvalues k = 1/50 {
            local `v'_`k' "`g`k''"
        }
    }
    forvalues i = 1/`neq' {
        local eq : word `i' of $DG_EQS
        if "`eq'" == "-" local eq ""
        local st : word `i' of $DG_STATS
        foreach mode in data means {
            local it ""
            local nm ""
            forvalues k = 1/50 {
                local it "`it';pr|-|`mode'|$DG_C1=`${DG_C1}_`k''"
                local nm "`nm' g`=string(`k', "%02.0f")'|"
            }
            local blk = cond("`mode'" == "data", "mp", "mpm")
            dgm_block `blk' "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
        }
        local it ""
        local nm ""
        forvalues k = 1/50 {
            local it "`it';cov|$DG_C1|data|$DG_C2=`${DG_C2}_`k''"
            local nm "`nm' g`=string(`k', "%02.0f")'|"
        }
        dgm_block ep "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
    }
    if "$DG_CNT" != "" dgcnt
end

capture program drop dg92
program define dg92
    if "$T_SPEC" == "bundled" {
        dg92b
        exit
    }
    local neq : word count $DG_EQS
    * the grids and x2's default values
    foreach v in x1 x2 income {
        dggrid `v'
        forvalues k = 1/50 {
            local `v'_`k' "`g`k''"
        }
    }
    tmoder x2 "$DG_WSUM"
    local z1 = trim(string(r(lo), "%21.17g"))
    local z2 = trim(string(r(m), "%21.17g"))
    local z3 = trim(string(r(hi), "%21.17g"))
    forvalues j = 1/3 {
        tp mod_x2 "" x2 "at`j'" value `z`j''
    }
    forvalues i = 1/`neq' {
        local eq : word `i' of $DG_EQS
        if "`eq'" == "-" local eq ""
        local st : word `i' of $DG_STATS
        if "$DG_NOLEV" != "1" {
            foreach mode in data means {
                local it ""
                local nm ""
                forvalues k = 1/50 {
                    local it "`it';pr|-|`mode'|x1=`x1_`k''"
                    local nm "`nm' g`=string(`k', "%02.0f")'|"
                }
                local blk = cond("`mode'" == "data", "mp_x1", "mpm_x1")
                dgm_block `blk' "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
            }
            local it ""
            local nm ""
            forvalues k = 1/50 {
                forvalues l = 1/3 {
                    local it "`it';pr|-|data|x1=`x1_`k'',f1=`l'"
                    local nm "`nm' g`=string(`k', "%02.0f")'|`l'.f1"
                }
            }
            dgm_block mpf_x1 "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
            local it ""
            local nm ""
            forvalues k = 1/50 {
                forvalues j = 1/3 {
                    local it "`it';pr|-|data|x1=`x1_`k'',x2=`z`j''"
                    local nm "`nm' g`=string(`k', "%02.0f")'|at`j'"
                }
            }
            dgm_block mpz_x1 "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
            local it ""
            local nm ""
            forvalues k = 1/50 {
                local it "`it';pr|-|data|income=`income_`k''"
                local nm "`nm' g`=string(`k', "%02.0f")'|"
            }
            dgm_block mp_inc "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
        }
        foreach set in "x2|ep_x1_x2" "income|ep_x1_inc" {
            gettoken mv blk : set, parse("|")
            local blk = substr("`blk'", 2, .)
            local it ""
            local nm ""
            forvalues k = 1/50 {
                local it "`it';cov|x1|data|`mv'=``mv'_`k''"
                local nm "`nm' g`=string(`k', "%02.0f")'|"
            }
            dgm_block `blk' "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
        }
        local it ""
        local nm ""
        forvalues k = 1/50 {
            forvalues l = 2/3 {
                local it "`it';dc|f1=`l'=1|data|x2=`x2_`k''"
                local nm "`nm' g`=string(`k', "%02.0f")'|`l'.f1"
            }
        }
        dgm_block ep_f1_x2 "`eq'" `st' $DG_A $DG_B "`it'" "`nm'"
        dgm_block ep_x2_f1 "`eq'" `st' $DG_A $DG_B ";cov|x2|data|f1=1;cov|x2|data|f1=2;cov|x2|data|f1=3" "x2|1.f1 x2|2.f1 x2|3.f1"
        * margins' own, cross-checks
        if "$DG_MARG" == "1" {
            local pr : word `i' of $DG_PRED
            if "`pr'" == "-" local pr ""
            local pr = subinstr("`pr'", "*", " ", .)
            local gl ""
            local zl ""
            forvalues k = 1/50 {
                local gl "`gl' `x1_`k''"
                local zl "`zl' `x2_`k''"
            }
            tempname MB MV
            if "$DG_NOLEV" != "1" {
                quietly margins, at(x1 = (`gl')) `pr'
                matrix `MB' = r(b)
                matrix `MV' = r(V)
                forvalues k = 1/50 {
                    tp x_mp_x1 "`eq'" "g`=string(`k', "%02.0f")'" "" b `MB'[1,`k']
                    tp x_mp_x1 "`eq'" "g`=string(`k', "%02.0f")'" "" se sqrt(`MV'[`k',`k'])
                }
            }
            quietly margins, dydx(x1) at(x2 = (`zl')) `pr'
            matrix `MB' = r(b)
            matrix `MV' = r(V)
            forvalues k = 1/50 {
                tp x_ep_x1_x2 "`eq'" "g`=string(`k', "%02.0f")'" "" b `MB'[1,`k']
                tp x_ep_x1_x2 "`eq'" "g`=string(`k', "%02.0f")'" "" se sqrt(`MV'[`k',`k'])
            }
        }
    }
    if "$DG_CNT" != "" dgcnt
end

local t0 = clock(c(current_time), "hms")
dgfits dg92
if "$DG_ONLY" == "" dgbundled dg92
display "elapsed " %9.1f (clock(c(current_time), "hms") - `t0') / 1000 " s"
tsave "`target'"
log close ref
