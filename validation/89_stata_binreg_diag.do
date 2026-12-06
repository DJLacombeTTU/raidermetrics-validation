* 89_stata_binreg_diag.do
*
* The Stata references for Binary Regression's new tests (DIAGNOSTICS_SPEC.md,
* Sections 4.3, 4.6 and 5.6; pipeline 89): the area under the ROC curve with
* DeLong's SE and its interval, the Hosmer-Lemeshow test and its group table,
* the ROC curve's points, and the link test. It runs once: its file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\89_stata_binreg_diag.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. Shared programs: validation/terms_stata_lib.do (the long
* form).
*
* Reads   validation/data/sim_binary.dta, sim_terms_binary.dta (committed);
*         <datadir>/sim_diag_binary.dta (script 87a), <datadir> the folder
*         named by RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/data
* Writes  <refdir>/stata_diag_binreg.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 89_stata_binreg_diag.log, to validation/output, or to the
*         same folder when RAIDERMETRICS_REF_DIR is set
*
* Fits at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), the design
* columns as named double variables; each spec and case reloads its data
* (Section 11.2).
* Specs (family binary; model logit or probit):
*   bundled   ybin on x1 x2 f1_2 f1_3 (sim_binary); logit and probit; cases
*             oim, robust, cluster, pw (the link test; the other blocks oim)
*   terms     ybin on x1 x2 x1x2 x1sq f1_2 f1_3 (sim_terms_binary); logit; oim
*   diag      ybin on x1 x2 f1_2 f1_3 (sim_diag_binary: an omitted square, a
*             probit index); logit and probit; oim
* Blocks:
*   roc       roctab ybin phat: area, se (DeLong, roctab's default), lb, ub
*             (the asymptotic normal interval, clipped to [0, 1]; Q-B2)
*   hl10, hl5 estat gof, group(10) and group(5): chi2, df, m (groups), p
*   hltab10   the groups of hl10, from xtile, _pctile and summarize (1.4.1,
*             PATCH_1_4_1_SPEC.md Section 4), one row per group (term = its
*             number): n, obs1, exp1, cut (the upper cutoff of phat); the
*             statistic they give must equal estat gof's r(chi2) and r(m), or
*             the do-file stops
*   rocpts    the ROC curve's points: for each distinct cutoff c of phat
*             (an event when phat >= c), in decreasing order (term = its
*             position), sens and fpr (1 - specificity)
*   link      the link test's refit, written out as linktest runs it with the
*             case's options typed (V1-F): ybin on _hat = predict, xb and
*             _hatsq, weighted as the fit; terms _hat, _hatsq: b, se, stat, p
*   x_link    linktest's own t of _hatsq (with the case's vce() typed),
*             reported, not judged
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
global D_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_diag_binreg.dta"
if _rc == 0 {
    display as error "`refdir'/stata_diag_binreg.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/89_stata_binreg_diag.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
include validation/terms_stata_lib.do
global T_FAM binary
global TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

capture program drop dprep
program define dprep
    args file terms
    use "`file'", clear
    gen double f1_2 = (f1 == 2)
    gen double f1_3 = (f1 == 3)
    if "`terms'" == "terms" {
        gen double x1x2 = x1 * x2
        gen double x1sq = x1^2
    }
end

* the link test's refit of the current fit (link, cols, vce and weight)
capture program drop dlink
program define dlink
    args link vce wt
    tempvar xb
    quietly predict double `xb', xb
    quietly gen double _hat = `xb'
    quietly gen double _hatsq = `xb'^2
    tempname hold
    _estimates hold `hold', restore
    local vo ""
    if "`vce'" != "" local vo "vce(`vce')"
    quietly `link' ybin _hat _hatsq `wt', `vo' $TOL
    foreach t in _hat _hatsq {
        tp link "" "`t'" "" b _b[`t']
        tp link "" "`t'" "" se _se[`t']
        tp link "" "`t'" "" stat `=_b[`t'] / _se[`t']'
        tp link "" "`t'" "" p `=2 * normal(-abs(_b[`t'] / _se[`t']))'
    }
    _estimates unhold `hold'
    drop _hat _hatsq
    local lo ""
    if "`vce'" != "" local lo "vce(`vce')"
    quietly linktest, `lo'
    tp x_link "" "_hatsq" "" stat r(t)
end

* ROC area, Hosmer-Lemeshow (with its table) and the ROC points of phat
capture program drop dfit
program define dfit
    args p
    quietly roctab ybin `p'
    tp roc "" "" "" area r(area)
    tp roc "" "" "" se r(se)
    tp roc "" "" "" lb r(lb)
    tp roc "" "" "" ub r(ub)
    foreach G in 10 5 {
        preserve
        quietly estat gof, group(`G')
        tp hl`G' "" "" "" chi2 r(chi2)
        tp hl`G' "" "" "" df r(df)
        tp hl`G' "" "" "" m r(m)
        tp hl`G' "" "" "" p r(p)
        local chi2_`G' = r(chi2)
        local m_`G' = r(m)
        restore
    }
    dhltab `p' 10 `chi2_10' `m_10'
    drocpts `p'
end

* the groups of estat gof, group(G), from Stata's own commands ([R] estat gof
* and [D] pctile, "Methods and formulas"; 1.4.1, PATCH_1_4_1_SPEC.md Section
* 4): each row's group is xtile's category of phat at G quantiles, empty
* categories formed no group; each group's cut is its upper percentile,
* _pctile's r(r#), and the last group's the largest phat (summarize's
* r(max)); n, obs1 and exp1 are summarize's count and sums by group. The
* statistic they give must equal estat gof's r(chi2) and their number r(m),
* or the do-file stops
capture program drop dhltab
program define dhltab
    args p G chi2 m
    preserve
    keep ybin `p'
    * Stata's sort state: Stata breaks ties in a sort with its own random-
    * number state, c(sortrngstate), which every sort advances. The later
    * vce(cluster) fits (link test, case cluster) sort by cluster_id, and the
    * order of the tied rows that sort gives moves their SEs in the last bits.
    * So this block must leave that state as the reference run had it: one
    * sort of the kept rows by phat, then the state saved, and put back after
    * xtile, _pctile and the sums, which sort too (1.4.1, Q2; DIAGNOSTICS_SPEC.md
    * Section 11.7)
    sort `p'
    local sortstate = c(sortrngstate)
    quietly {
        xtile grp = `p', nquantiles(`G')
        _pctile `p', nquantiles(`G')
        gen double cut = .
        forvalues k = 1/`=`G' - 1' {
            replace cut = r(r`k') if grp == `k'
        }
        summarize `p'
        replace cut = r(max) if grp == `G'
    }
    tempname mine nn oo ee
    scalar `mine' = 0
    local g = 0
    forvalues k = 1/`G' {
        quietly count if grp == `k'
        if r(N) == 0 continue
        local ++g
        quietly summarize ybin if grp == `k'
        scalar `nn' = r(N)
        scalar `oo' = r(sum)
        quietly summarize `p' if grp == `k'
        scalar `ee' = r(sum)
        quietly summarize cut if grp == `k'
        tp hltab`G' "" "`g'" "" n `nn'
        tp hltab`G' "" "`g'" "" obs1 `oo'
        tp hltab`G' "" "`g'" "" exp1 `ee'
        tp hltab`G' "" "`g'" "" cut r(min)
        scalar `mine' = `mine' + (`oo' - `ee')^2 / (`ee' * (1 - `ee' / `nn'))
    }
    if abs(`mine' - `chi2') > 1e-9 * max(1, abs(`chi2')) | `g' != `m' {
        display as error "the groups give chi2 " %21.17g `mine' " and `g' groups; estat gof gives `chi2' and `m'"
        exit 9
    }
    display as text "hltab`G': `g' groups; chi2 " %21.17g `mine' " (estat gof " %21.17g `chi2' ")"
    set sortrngstate `sortstate'
    restore
end

* the ROC points, each distinct cutoff in decreasing order
capture program drop drocpts
program define drocpts
    args p
    preserve
    keep ybin `p'
    quietly count if ybin == 1
    local n1 = r(N)
    quietly count if ybin == 0
    local n0 = r(N)
    gsort -`p'
    quietly {
        gen double tp1 = sum(ybin == 1)
        gen double fp1 = sum(ybin == 0)
        * within a tie of phat, the row with the largest counts (sort is not
        * stable within ties)
        bysort `p' (tp1 fp1): keep if _n == _N
        gsort -`p'
    }
    forvalues i = 1/`=_N' {
        tp rocpts "" "`i'" "" sens `=tp1[`i'] / `n1''
        tp rocpts "" "`i'" "" fpr `=fp1[`i'] / `n0''
    }
    restore
end

* ---------------------------------------------------------------- the specs
local c4 "x1 x2 f1_2 f1_3"
foreach link in logit probit {
    global T_MODEL `link'
    global T_SPEC bundled
    global T_CASE oim
    dprep "validation/data/sim_binary.dta"
    quietly `link' ybin `c4', $TOL
    tempvar p
    quietly predict double `p', pr
    dfit `p'
    dlink `link' "" ""
    foreach c in robust cluster pw {
        global T_CASE `c'
        dprep "validation/data/sim_binary.dta"
        if "`c'" == "pw" {
            quietly `link' ybin `c4' [pw = w], $TOL
            dlink `link' "" "[pw = w]"
        }
        else {
            local v = cond("`c'" == "robust", "robust", "cluster cluster_id")
            quietly `link' ybin `c4', vce(`v') $TOL
            dlink `link' "`v'" ""
        }
    }
    global T_SPEC diag
    global T_CASE oim
    dprep "$D_DATADIR/sim_diag_binary.dta"
    quietly `link' ybin `c4', $TOL
    tempvar p
    quietly predict double `p', pr
    dfit `p'
    dlink `link' "" ""
}
global T_MODEL logit
global T_SPEC terms
global T_CASE oim
dprep "validation/data/sim_terms_binary.dta" terms
quietly logit ybin x1 x2 x1x2 x1sq f1_2 f1_3, $TOL
tempvar p
quietly predict double `p', pr
dfit `p'
dlink logit "" ""

tsave "`refdir'/stata_diag_binreg.dta"
log close ref
