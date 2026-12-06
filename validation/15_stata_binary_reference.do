* 15_stata_binary_reference.do
*
* Stata references for the binary regression analysis (LOGIT_SPEC.md,
* Section 4): logit and probit under model-based (OIM), robust and clustered
* standard errors, unweighted and with [pweight=w]; odds ratios; margins,
* dydx(*), margins, dydx(*) atmeans, and margins f1; fit statistics;
* estat classification at cutoffs 0.5 and 0.3; lroc and estat ic wherever
* Stata allows them; and the edge cases (a) to (n).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\15_stata_binary_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/data/sim_binary.dta   (written by script 14)
* Writes  validation/output/15_stata_binary_reference.log
*         validation/reference/stata_binreg_<family>.dta, one file per quantity family:
*           coef   r(table) of each fit: b, se, z, pvalue, ll, ul
*           vcov   e(V) of each fit, and r(V) of each margins call
*           fit    e() scalars and strings, and the sum of weights
*           or     r(table) of logit, or (logit only)
*           ame    r(table) of margins, dydx(*)
*           mem    r(table) and r(at) of margins, dydx(*) atmeans
*           pm     r(table) of margins f1
*           class  estat classification at cutoffs 0.5 and 0.3, and the four
*                  counts by hand (unweighted; with weights, the return code)
*           roc    lroc (unweighted; with weights, the return code)
*           ic     estat ic, r(S)
*         validation/reference/stata_binary_edge_behavior.dta   the edge cases
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Every file has the same columns. The first four name the fit: case ("main",
* or the edge-case letter), model (logit, probit), se_type (oim, robust,
* cluster) and weights (none, w). Then block (coef, or, ame, mem, pm, fit,
* class, roc, ic), term and col (the canonical term names: the equation
* prefix is removed and a base or bn marker on a factor level is dropped, so
* "ybin:1b.f1" and "1bn.f1" both become "1.f1"), quantity, value (double,
* full precision) and strvalue (for string results such as e(chi2type)).
* Each file's data label names its family.
*
* All fits use tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)
* (LOGIT_SPEC.md, Section 1, Estimation; script 13). Reference files are
* immutable (CLAUDE.md, hard rule 1): the do-file stops before computing
* anything if any target file exists, collects every result in frames, and
* saves all files at the end without replace.

version 19
clear all
set more off

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local ref : env RAIDERMETRICS_REF_DIR
local outdir "validation/output"
if "`ref'" != "" local outdir = subinstr("`ref'", "\", "/", .)
if "`ref'" == "" local ref "validation/reference"
local ref = subinstr("`ref'", "\", "/", .)
local families "coef vcov fit or ame mem pm class roc ic"

foreach f of local families {
    capture confirm file "`ref'/stata_binreg_`f'.dta"
    if _rc == 0 {
        display as error "`ref'/stata_binreg_`f'.dta exists; reference files are never overwritten"
        exit 602
    }
}
capture confirm file "`ref'/stata_binary_edge_behavior.dta"
if _rc == 0 {
    display as error "`ref'/stata_binary_edge_behavior.dta exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/15_stata_binary_reference.log", replace text name(ref)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Options on every fit: `TOL'"

foreach f in `families' edge {
    capture frame drop F_`f'
    frame create F_`f' str12 case str8 model str8 se_type str4 weights str6 block ///
        str32 term str32 col str24 quantity double value str32 strvalue
}

* Post one row to frame `fr', labeled with the current fit (globals C_*).
* `value' must be an expression without spaces.
capture program drop prow
program define prow
    args fr block term col quantity value strvalue
    frame post `fr' ("$C_case") ("$C_model") ("$C_se") ("$C_wt") ("`block'") ///
        ("`term'") ("`col'") ("`quantity'") (`value') ("`strvalue'")
end

* The canonical term name: no equation prefix, no base marker
capture program drop canon
program define canon, rclass
    args t
    local t = ustrregexrf("`t'", "^[^:]*:", "")
    if regexm("`t'", "^([0-9]+)bn?\.(.+)$") local t = regexs(1) + "." + regexs(2)
    return local name "`t'"
end

* Post the rows b, se, z, pvalue, ll and ul of the matrix `T' (an r(table))
capture program drop post_table
program define post_table
    args fr block T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            prow `fr' `block' "`r(name)'" "" `q' `T'[`i',`j']
        }
    }
end

* Post every element of the square matrix `V'
capture program drop post_vcov
program define post_vcov
    args fr block V
    local rn : rowfullnames `V'
    local cn : colfullnames `V'
    local k = rowsof(`V')
    forvalues i = 1/`k' {
        local ri : word `i' of `rn'
        canon `ri'
        local r1 "`r(name)'"
        forvalues j = 1/`k' {
            local cj : word `j' of `cn'
            canon `cj'
            prow `fr' `block' "`r1'" "`r(name)'" V `V'[`i',`j']
        }
    }
end

* Post the e() results of the current fit to frame `fr'
capture program drop post_fit
program define post_fit
    args fr wvar
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank converged ic {
        prow `fr' fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce vcetype wtype {
        prow `fr' fit "" "" `s' . "`e(`s')'"
    }
    if "`wvar'" != "" {
        quietly summarize `wvar' if e(sample), meanonly
        local sw = r(sum)
    }
    else local sw = e(N)
    prow `fr' fit "" "" sum_w `sw'
end

* Post an edge-case fit that returned `rc' (0 or an error code). With the
* fit, the eigenvalues of e(V), sorted from largest to smallest, as eig_1 to
* eig_k (symeigenvalues()), so that the rank can be read at any tolerance.
capture program drop post_edge
program define post_edge
    args rc wvar
    prow F_edge fit "" "" rc `rc'
    if `rc' == 0 {
        tempname T V
        matrix `T' = r(table)
        matrix `V' = e(V)
        post_table F_edge coef `T'
        post_vcov F_edge coef `V'
        post_fit F_edge `wvar'
        local k = colsof(`V')
        mata: st_local("eig_k", strofreal(cols(symeigenvalues(st_matrix("e(V)")))))
        assert `eig_k' == `k'
        mata: eig_sorted = sort(symeigenvalues(st_matrix("e(V)"))', -1)'
        forvalues j = 1/`k' {
            mata: st_numscalar("eig_`j'", eig_sorted[`j'])
            prow F_edge fit "" "" eig_`j' scalar(eig_`j')
        }
        scalar drop _all
    }
end

use "validation/data/sim_binary.dta", clear
assert _N == 2000
count if ybin == 1
assert r(N) == 587

* Main references -------------------------------------------------------------
foreach m in logit probit {
    foreach spec in oim robust cluster pw_robust pw_cluster {
        local wt = cond(substr("`spec'", 1, 3) == "pw_", "[pweight=w]", "")
        local wvar = cond("`wt'" != "", "w", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        global C_case "main"
        global C_model "`m'"
        global C_se "`v'"
        global C_wt = cond("`wt'" == "", "none", "w")
        display as text _n "==== `m', `spec'"

        `m' ybin x1 x2 i.f1 `wt', vce(`vce') `TOL'
        assert e(converged) == 1
        tempname T V
        matrix `T' = r(table)
        matrix `V' = e(V)
        post_table F_coef coef `T'
        post_vcov F_vcov coef `V'
        post_fit F_fit `wvar'

        if "`m'" == "logit" {
            logit, or
            matrix `T' = r(table)
            post_table F_or or `T'
        }

        margins, dydx(*)
        matrix `T' = r(table)
        matrix `V' = r(V)
        post_table F_ame ame `T'
        post_vcov F_vcov ame `V'

        margins, dydx(*) atmeans
        matrix `T' = r(table)
        matrix `V' = r(V)
        tempname A
        matrix `A' = r(at)
        post_table F_mem mem `T'
        post_vcov F_vcov mem `V'
        local an : colfullnames `A'
        forvalues j = 1/`=colsof(`A')' {
            local tj : word `j' of `an'
            canon `tj'
            prow F_mem mem "`r(name)'" "" at `A'[1,`j']
        }

        margins f1
        matrix `T' = r(table)
        matrix `V' = r(V)
        post_table F_pm pm `T'
        post_vcov F_vcov pm `V'

        estat ic
        tempname S
        matrix `S' = r(S)
        local sn : colnames `S'
        forvalues j = 1/`=colsof(`S')' {
            local sj : word `j' of `sn'
            prow F_ic ic "" "" `sj' `S'[1,`j']
        }

        if "`wt'" == "" {
            capture drop phat
            predict double phat if e(sample), pr
            foreach c in 0.5 0.3 {
                estat classification, cutoff(`c')
                local sc : r(scalars)
                foreach s of local sc {
                    prow F_class class "" "`c'" `s' r(`s')
                }
                * The four counts by hand, classifying as positive when phat >= cutoff
                quietly count if e(sample) & ybin == 1 & phat >= `c'
                prow F_class class "" "`c'" count_tp r(N)
                quietly count if e(sample) & ybin == 1 & phat < `c'
                prow F_class class "" "`c'" count_fn r(N)
                quietly count if e(sample) & ybin == 0 & phat >= `c'
                prow F_class class "" "`c'" count_fp r(N)
                quietly count if e(sample) & ybin == 0 & phat < `c'
                prow F_class class "" "`c'" count_tn r(N)
            }
            lroc, nograph
            prow F_roc roc "" "" area r(area)
            prow F_roc roc "" "" N r(N)
            drop phat
        }
        else {
            capture noisily estat classification
            prow F_class class "" "" rc _rc
            capture noisily lroc, nograph
            prow F_roc roc "" "" rc _rc
        }
    }
}

* Edge cases ---------------------------------------------------------------------
* Each is built from sim_binary.dta as in scripts 12 and 14b and fit under OIM
* unless stated. A fit that fails is recorded by its return code.
global C_se "oim"
global C_wt "none"
preserve
set seed 20261027
generate double xsep = ybin + 0.5 * runiform()
generate double xquasi = cond(x1 > 1, 1, cond(ybin == 1, 1 + runiform(), runiform()))
generate byte fa = f1
replace fa = 4 if ybin == 1 & x1 > 1.5
generate byte fg = f1
replace fg = 4 if ybin == 0 & x1 < -1.5
generate byte fh1 = f1
replace fh1 = 0 if ybin == 1 & x1 > 1.2
generate byte fh2 = f1
replace fh2 = 0 if ybin == 0 & x1 < -1.2
generate byte yconst = 1
generate byte y012 = ybin + (ybin == 1 & x1 > 1)
generate byte y12 = ybin + 1
generate byte ycomb = (x1 + x2 > 0.5)
generate double xa = round(x1)
generate double xb = round(x2)
generate byte yq = cond(xa + xb > 0, 1, cond(xa + xb < 0, 0, ybin))
generate double x3 = x1 + x2
foreach g in 3 5 6 {
    generate byte g`g' = mod(cluster_id - 1, `g') + 1
}
generate double one = 1

foreach m in logit probit {
    global C_model "`m'"
    global C_se "oim"
    global C_wt "none"
    foreach c in a b c d e f g h1 h2 i1 i2 l {
        global C_case "`c'"
        if "`c'" == "a"  local cmd "`m' ybin x1 x2 i.fa"
        if "`c'" == "b"  local cmd "`m' ybin x1 xsep"
        if "`c'" == "c"  local cmd "`m' ybin x1 x2 xquasi"
        if "`c'" == "d"  local cmd "`m' yconst x1 x2"
        if "`c'" == "e"  local cmd "`m' y012 x1 x2 i.f1"
        if "`c'" == "f"  local cmd "`m' y12 x1 x2 i.f1"
        if "`c'" == "g"  local cmd "`m' ybin x1 x2 i.fg"
        if "`c'" == "h1" local cmd "`m' ybin x1 x2 i.fh1"
        if "`c'" == "h2" local cmd "`m' ybin x1 x2 i.fh2"
        if "`c'" == "i1" local cmd "`m' ycomb x1 x2 i.f1"
        if "`c'" == "i2" local cmd "`m' yq xa xb i.f1"
        if "`c'" == "l"  local cmd "`m' ybin x1 x2 i.f1 x3"
        display as text _n "==== edge `c', `m': `cmd'"
        capture noisily `cmd', `TOL'
        post_edge `=_rc'
    }

    * (j) Intercept only
    foreach spec in oim robust cluster pw_cluster {
        local wt = cond("`spec'" == "pw_cluster", "[pweight=w]", "")
        local wvar = cond("`wt'" != "", "w", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        global C_case "j"
        global C_se "`v'"
        global C_wt = cond("`wt'" == "", "none", "w")
        display as text _n "==== edge j, `m', `spec'"
        capture noisily `m' ybin `wt', vce(`vce') `TOL'
        post_edge `=_rc' `wvar'
    }

    * (k) 3, 5 and 6 clusters with 4 slopes
    foreach g in 3 5 6 {
        global C_case "k`g'"
        global C_se "cluster"
        global C_wt "none"
        display as text _n "==== edge k, `g' clusters, `m'"
        capture noisily `m' ybin x1 x2 i.f1, vce(cluster g`g') `TOL'
        post_edge `=_rc'
    }

    * (m) Missing, zero and negative weights, clustered
    foreach c in missing zero negative all {
        capture drop wm
        generate double wm = w
        if "`c'" == "missing" | "`c'" == "all" replace wm = . in 1/3
        if "`c'" == "zero" | "`c'" == "all" replace wm = 0 in 4/6
        if "`c'" == "negative" | "`c'" == "all" replace wm = -1 in 7/9
        global C_case "m_`c'"
        global C_se "cluster"
        global C_wt "wm"
        display as text _n "==== edge m `c', `m'"
        capture noisily `m' ybin x1 x2 i.f1 [pweight=wm], vce(cluster cluster_id) `TOL'
        post_edge `=_rc' wm
    }

    * (n) All weights 1
    foreach v in robust cluster {
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        global C_case "n"
        global C_se "`v'"
        global C_wt "one"
        display as text _n "==== edge n, `v', `m'"
        capture noisily `m' ybin x1 x2 i.f1 [pweight=one], vce(`vce') `TOL'
        post_edge `=_rc' one
    }
}
restore

* Save every file, without replace ----------------------------------------------
local lab_coef  "logit/probit coefficient tables, r(table)"
local lab_vcov  "logit/probit e(V), and margins r(V)"
local lab_fit   "logit/probit e() results and sum of weights"
local lab_or    "logit, or: odds-ratio tables, r(table)"
local lab_ame   "margins, dydx(*): r(table)"
local lab_mem   "margins, dydx(*) atmeans: r(table) and r(at)"
local lab_pm    "margins f1: r(table)"
local lab_class "estat classification at 0.5 and 0.3, and counts"
local lab_roc   "lroc, nograph: r(area)"
local lab_ic    "estat ic: r(S)"
foreach f of local families {
    frame F_`f' {
        label data "Stata `c(stata_version)' reference, `lab_`f''"
        note: Written by validation/15_stata_binary_reference.do on `c(current_date)'; columns case, model, se_type and weights name each fit.
        save "`ref'/stata_binreg_`f'.dta"
    }
}
frame F_edge {
    label data "Stata `c(stata_version)' reference, binary edge cases (a) to (n)"
    note: Written by validation/15_stata_binary_reference.do on `c(current_date)'; see LOGIT_SPEC.md, Section 4.
    save "`ref'/stata_binary_edge_behavior.dta"
}

log close ref
