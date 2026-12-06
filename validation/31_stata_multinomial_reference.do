* 31_stata_multinomial_reference.do
*
* The Stata references for the multinomial regression analysis
* (MULTINOMIAL_SPEC.md, Section 4, "The reference grid"): mlogit and mprobit
* on validation/data/sim_multinomial.dta, mode on x1, x2 and i.f1, for
* OIM, robust, clustered, weighted robust and weighted clustered SEs, with the
* base outcome set explicitly to the first category (Car) because Stata's
* default is the most frequent; and with base Train for the logit's OIM and
* clustered fits and the probit's OIM fit.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\31_stata_multinomial_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Writes the reference files once, without replace, and never modifies them
* afterwards (CLAUDE.md, hard rule 1): stata_mnreg_<family>.dta in
* validation/reference, or in the folder named by the environment variable
* RAIDERMETRICS_REF_DIR when it is set (a scratch folder, for a dry run or a
* verification). The do-file stops if any of its files exists there.
* Also writes validation/output/31_stata_multinomial_reference.log, or the log
* in that folder when RAIDERMETRICS_REF_DIR is set.
*
* Every fit is at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14); the
* probit at intpoints(100) (MULTINOMIAL_SPEC.md, MD4: from 30 points on its
* estimates are within 3e-15 of an integrate() reference, at 15 points 1.6e-8).
* Before any file is written the do-file asserts, for every fit, converged = 1
* and every element of e(gradient) below 1e-9 in absolute value (the log
* likelihood is a sum over 2,000 rows).
*
* Families (one file each): coef (r(table): b, se, z, pvalue, ll, ul), vcov
* (e(V)), fit (e() results, the null log likelihood, the LR model test),
* rrr (logit: mlogit, rrr), ame (margins, dydx(*)), mem (margins, dydx(*)
* atmeans, with r(at)), pm (margins f1), ic (estat ic), ptest (each
* predictor across every equation: Wald by test, LR by lrtest against the
* refit without it), ctest (combining each pair of outcomes: Wald by test of
* the slope contrasts, LR by lrtest against the fit with constraints()).
* LR tests only for the unweighted OIM fits (CONVENTIONS 3 and 4).
* mprobit stores no e(ll_0): the null log likelihood is the constant-only
* fit's, checked against the closed form sum W_j ln(W_j / W) before saving.
*
* Long form: family, case, link, se_type, weights, base, term, quantity,
* value, strvalue. Terms: <outcome>:x1, <outcome>:2.f1, <outcome>:_cons for
* coefficients (the base equation and the base level omitted), and
* <term>:out<j> for a margin on outcome j (term x1, x2, 2.f1, 3.f1; for
* predictive margins 1.f1, 2.f1, 3.f1); tests by term (x1, x2, f1) or by pair
* (Car & Bus, ...).

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local outdir "validation/output"
if "`refdir'" != "" local outdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
local families "coef vcov fit rrr ame mem pm ic ptest ctest"
foreach f of local families {
    capture confirm file "`refdir'/stata_mnreg_`f'.dta"
    if _rc == 0 {
        display as error "`refdir'/stata_mnreg_`f'.dta exists; reference files are never overwritten"
        exit 602
    }
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/31_stata_multinomial_reference.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Reference folder: `refdir'"
display "Tolerances: `TOL'; probit intpoints(100)"
which mlogit
which mprobit

capture frame drop F
frame create F str8 family str24 case str8 link str8 se_type str4 weights str8 base str60 term str24 quantity double value str244 strvalue

capture program drop setc
program define setc
    args case link se wt base
    global C_case "`case'"
    global C_link "`link'"
    global C_se "`se'"
    global C_wt "`wt'"
    global C_base "`base'"
end

capture program drop prow
program define prow
    args family term quantity value strvalue
    frame post F ("`family'") ("$C_case") ("$C_link") ("$C_se") ("$C_wt") ("$C_base") ("`term'") ("`quantity'") (`value') (`"`strvalue'"')
end

* The fit command for the current case
capture program drop fitcmd
program define fitcmd, rclass
    args link se wt base extra
    local cmd = cond("`link'" == "logit", "mlogit", "mprobit")
    local ip = cond("`link'" == "probit", "intpoints(100)", "")
    local wexp = cond("`wt'" == "w", "[pweight = w]", "")
    local vce = cond("`se'" == "oim", "vce(oim)", cond("`se'" == "robust", "vce(robust)", "vce(cluster cluster_id)"))
    return local cmd "`cmd' mode x1 x2 i.f1 `wexp', baseoutcome(`base') `vce' `ip' $TOL `extra'"
end
global TOL "`TOL'"

* The columns of e(b) that are estimated (not the base equation's, not a base
* level's): their positions in $KEEP, their canonical names in $KEEPN
capture program drop keepcols
program define keepcols
    tempname B
    matrix `B' = e(b)
    _ms_omit_info `B'
    tempname OM
    matrix `OM' = r(omit)
    local names : colfullnames `B'
    global KEEP ""
    global KEEPN ""
    local k = colsof(`B')
    forvalues j = 1/`k' {
        if `OM'[1, `j'] == 0 {
            local t : word `j' of `names'
            global KEEP "$KEEP `j'"
            global KEEPN "$KEEPN `t'"
        }
    }
end

* Post r(table)'s rows for the kept columns
capture program drop post_rtable
program define post_rtable
    args family T
    local i = 0
    foreach j of global KEEP {
        local ++i
        local t : word `i' of $KEEPN
        foreach q in b se z pvalue ll ul {
            local r = rownumb(`T', "`q'")
            if !missing(`r') prow `family' "`t'" `q' `T'[`r',`j']
        }
    }
end

* Post e(V) for the kept rows and columns
capture program drop post_vcov
program define post_vcov
    tempname V
    matrix `V' = e(V)
    local i = 0
    foreach a of global KEEP {
        local ++i
        local ta : word `i' of $KEEPN
        local l = 0
        foreach b of global KEEP {
            local ++l
            local tb : word `l' of $KEEPN
            prow vcov "`ta'|`tb'" V `V'[`a',`b']
        }
    }
end

* The canonical name of a margins column: x1:1bn._predict -> x1:out1,
* 2.f1:3._predict -> 2.f1:out3, 2._predict#3.f1 -> 3.f1:out2. Base-level
* columns (1b.f1:...) are left out of dydx results ("" returned)
capture program drop mcanon
program define mcanon, rclass
    args t
    if ustrregexm("`t'", "^([0-9]+)[a-z]*\._predict#([0-9]+)[a-z]*\.(.+)$") {
        return local name = ustrregexs(2) + "." + ustrregexs(3) + ":out" + ustrregexs(1)
        exit
    }
    if ustrregexm("`t'", "^[0-9]+b[a-z]*\.") {
        return local name ""
        exit
    }
    if ustrregexm("`t'", "^(.+):([0-9]+)[a-z]*\._predict$") {
        return local name = ustrregexs(1) + ":out" + ustrregexs(2)
        exit
    }
    display as error "margins column `t' not recognized"
    exit 498
end

capture program drop post_margins
program define post_margins
    args family
    tempname T
    matrix `T' = r(table)
    local names : colfullnames `T'
    local k = colsof(`T')
    forvalues j = 1/`k' {
        local t : word `j' of `names'
        mcanon "`t'"
        local nm "`r(name)'"
        if "`nm'" == "" continue
        foreach q in b se z pvalue ll ul {
            local r = rownumb(`T', "`q'")
            if !missing(`r') prow `family' "`nm'" `q' `T'[`r',`j']
        }
    }
end

capture program drop post_test
program define post_test
    args family term
    foreach s in chi2 df p {
        prow `family' "`term'" `s' r(`s')
    }
end

* The null log likelihood: the constant-only fit, and the closed form
capture program drop null_ll
program define null_ll, rclass
    args link wt
    local wexp = cond("`wt'" == "w", "[pweight = w]", "")
    local ip = cond("`link'" == "probit", "intpoints(100)", "")
    local cmd = cond("`link'" == "logit", "mlogit", "mprobit")
    quietly `cmd' mode `wexp', baseoutcome(1) `ip' $TOL
    return scalar ll0 = e(ll)
    preserve
    if "`wt'" == "w" collapse (sum) W = w, by(mode)
    else {
        generate byte one = 1
        collapse (sum) W = one, by(mode)
    }
    quietly summarize W
    generate double t = W * ln(W / r(sum))
    quietly summarize t
    return scalar closed = r(sum)
    restore
end

use "validation/data/sim_multinomial.dta", clear
assert _N == 2000
tabulate mode
local labs "Car Bus Train Walk"

* ------------------------------------------------------------- the grid
foreach link in logit probit {
    null_ll `link' ""
    scalar LL0_unw_`link' = r(ll0)
    display as text "`link': null ll, constant-only fit " %21.15g r(ll0) ", closed form " %21.15g r(closed) "; reldif " %9.3e reldif(r(ll0), r(closed))
    assert reldif(r(ll0), r(closed)) < 1e-12
    null_ll `link' w
    scalar LL0_w_`link' = r(ll0)
    display as text "`link', weighted: null ll, constant-only fit " %21.15g r(ll0) ", closed form " %21.15g r(closed) "; reldif " %9.3e reldif(r(ll0), r(closed))
    assert reldif(r(ll0), r(closed)) < 1e-12
}

foreach link in logit probit {
    foreach c in oim robust cluster pw_robust pw_cluster {
        local wt = cond(substr("`c'", 1, 3) == "pw_", "w", "")
        local se = subinstr("`c'", "pw_", "", 1)
        foreach base in 1 3 {
            if `base' == 3 & !(("`link'" == "logit" & inlist("`c'", "oim", "cluster")) | ("`link'" == "probit" & "`c'" == "oim")) continue
            local bname : word `base' of `labs'
            setc `link'_`c'_b`base' `link' `se' "`wt'" `bname'
            fitcmd `link' `se' "`wt'" `base'
            local cmd "`r(cmd)'"
            display as text _n "==== $C_case: `cmd'"
            timer clear 1
            timer on 1
            quietly `cmd'
            tempname T G
            matrix `T' = r(table)
            matrix `G' = e(gradient)
            timer off 1
            quietly timer list 1
            mata: st_numscalar("GMAX", max(abs(st_matrix("`G'"))))
            display as text "  converged " e(converged) ", iterations " e(ic) ", max |gradient| " %9.3e scalar(GMAX) ", ll " %21.15g e(ll) ", " %6.1f r(t1) " s"
            assert e(converged) == 1
            assert scalar(GMAX) < 1e-9
            keepcols
            post_rtable coef `T'
            post_vcov
            foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank ic converged k_out baseout {
                prow fit "" `s' e(`s')
            }
            foreach s in chi2type vce vcetype wtype {
                prow fit "" `s' . "`e(`s')'"
            }
            prow fit "" max_abs_gradient scalar(GMAX)
            local w2 = cond("`wt'" == "w", "w", "unw")
            local ll0 = scalar(LL0_`w2'_`link')
            prow fit "" ll0_null_fit `ll0'
            prow fit "" lr_model 2*(e(ll)-(`ll0'))
            prow fit "" r2_mcfadden 1-e(ll)/(`ll0')
            * Relative risk ratios (logit)
            if "`link'" == "logit" {
                quietly mlogit, rrr
                tempname R
                matrix `R' = r(table)
                post_rtable rrr `R'
            }
            * Margins (every case at base 1; at base 3, the logit OIM fit only, as a check)
            if `base' == 1 | ("`link'" == "logit" & "`c'" == "oim") {
                quietly `cmd'
                timer clear 2
                timer on 2
                quietly margins, dydx(*)
                post_margins ame
                quietly margins, dydx(*) atmeans
                tempname AT
                matrix `AT' = r(at)
                post_margins mem
                local an : colnames `AT'
                forvalues j = 1/`=colsof(`AT')' {
                    local a : word `j' of `an'
                    prow mem "at:`a'" at `AT'[1,`j']
                }
                quietly margins f1
                post_margins pm
                timer off 2
                quietly timer list 2
                display as text "  margins: " %6.1f r(t2) " s"
                quietly `cmd'
            }
            * estat ic
            quietly estat ic
            tempname S
            matrix `S' = r(S)
            local sn : colnames `S'
            forvalues j = 1/`=colsof(`S')' {
                local a : word `j' of `sn'
                prow ic "" `a' `S'[1,`j']
            }
            * The tests, at base 1 only (neither depends on the base)
            if `base' == 1 {
                estimates store full
                quietly test x1
                post_test ptest x1
                quietly test x2
                post_test ptest x2
                quietly test 2.f1 3.f1
                post_test ptest f1
                forvalues a = 1/3 {
                    forvalues b = `=`a' + 1'/4 {
                        local na : word `a' of `labs'
                        local nb : word `b' of `labs'
                        if `a' == 1 quietly test [`nb']: x1 x2 2.f1 3.f1
                        else quietly test ([`na']x1 = [`nb']x1) ([`na']x2 = [`nb']x2) ([`na']2.f1 = [`nb']2.f1) ([`na']3.f1 = [`nb']3.f1)
                        post_test ctest "`na' & `nb'"
                        prow ctest "`na' & `nb'" type . "Wald"
                    }
                }
                if "`c'" == "oim" {
                    * LR: each predictor dropped, on the same rows
                    foreach v in x1 x2 f1 {
                        local rhs = cond("`v'" == "x1", "x2 i.f1", cond("`v'" == "x2", "x1 i.f1", "x1 x2"))
                        local cmdr = subinstr("`cmd'", "x1 x2 i.f1", "`rhs'", 1)
                        quietly `cmdr'
                        assert e(converged) == 1
                        estimates store red
                        quietly lrtest full red
                        prow ptest_lr "`v'" chi2 r(chi2)
                        prow ptest_lr "`v'" df r(df)
                        prow ptest_lr "`v'" p r(p)
                        estimates drop red
                    }
                    * LR: each pair of outcomes combined, by constraints()
                    forvalues a = 1/3 {
                        forvalues b = `=`a' + 1'/4 {
                            local na : word `a' of `labs'
                            local nb : word `b' of `labs'
                            constraint drop _all
                            local k = 0
                            foreach s in x1 x2 2.f1 3.f1 {
                                local ++k
                                if `a' == 1 constraint `k' [`nb']`s' = 0
                                else constraint `k' [`na']`s' = [`nb']`s'
                            }
                            quietly `cmd' constraints(1/4)
                            assert e(converged) == 1
                            estimates store con
                            quietly lrtest full con
                            prow ctest_lr "`na' & `nb'" chi2 r(chi2)
                            prow ctest_lr "`na' & `nb'" df r(df)
                            prow ctest_lr "`na' & `nb'" p r(p)
                            estimates drop con
                        }
                    }
                    constraint drop _all
                }
                estimates drop full
            }
        }
    }
}

* ---------------------------------------------------------------- files
* The LR tests join their families, with quantities lr_chi2, lr_df and lr_p,
* so that the Wald and LR rows of a term or pair never collide
frame F: save "`refdir'/_mnreg_all_tmp.dta", replace
foreach f of local families {
    preserve
    use "`refdir'/_mnreg_all_tmp.dta", clear
    keep if family == "`f'" | ("`f'" == "ptest" & family == "ptest_lr") | ("`f'" == "ctest" & family == "ctest_lr")
    replace quantity = "lr_" + quantity if inlist(family, "ptest_lr", "ctest_lr")
    replace family = "`f'"
    assert _N > 0
    save "`refdir'/stata_mnreg_`f'.dta"
    display as text "wrote `refdir'/stata_mnreg_`f'.dta: " _N " rows"
    restore
}
erase "`refdir'/_mnreg_all_tmp.dta"
log close ref
