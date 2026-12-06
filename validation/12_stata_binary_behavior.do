* 12_stata_binary_behavior.do
*
* Exploratory, for version 0.3 (binary outcomes, Phase L0): how Stata's
* -logit- and -probit- report inference, robust and clustered SEs, model
* tests, probability weights, marginal effects, odds ratios, perfect
* prediction, the outcome coding rule, convergence, and the classification,
* ROC and information-criterion postestimation commands. Nothing it writes
* is a reference file.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\12_stata_binary_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  validation/output/12_stata_binary_behavior.log
*         validation/output/12_sim_binary.dta           the data with ybin
*         validation/output/12_stata_binary_results.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* The outcome is ybin = (y > the 70th percentile of y), so the event rate is
* 30 percent. Models: ybin on x1, x2 and i.f1; f1 is also entered as the
* explicit dummies d2 and d3 for the Mata checks, which recompute Stata's
* results from candidate formulas.
*
* Parts
*   a-c  inference, robust and clustered multipliers, LR and Wald tests
*   d    probability weights with each vce() option
*   e    margins, dydx(*): AMEs and discrete changes, delta-method SEs
*   f    margins, dydx(*) atmeans, and margins f1
*   g    logit, or
*   h    perfect prediction and an outcome that does not vary
*   i    outcomes coded 0/1/2 and 1/2
*   j    convergence
*   k    estat classification, lroc, estat ic
*
* The results file is in long form: case, quantity, term, value.

version 19
clear all
set more off

local outdir : env RAIDERMETRICS_REF_DIR
if "`outdir'" == "" local outdir "validation/output"
local outdir = subinstr("`outdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/12_stata_binary_behavior.log", replace text name(bin)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

capture frame drop bres
frame create bres str28 case str16 quantity str32 term double value

* Record the current fit: r(table) rows and e() scalars.
capture program drop post_fit
program define post_fit
    args case
    tempname T
    matrix `T' = r(table)
    local terms : colfullnames `T'
    local rows : rownames `T'
    local stat : word 3 of `rows'
    local k = colsof(`T')
    foreach q in b se pvalue ll ul {
        local i = rownumb(`T', "`q'")
        forvalues j = 1/`k' {
            local tj : word `j' of `terms'
            frame post bres ("`case'") ("`q'") ("`tj'") (`T'[`i', `j'])
        }
    }
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank ic converged {
        frame post bres ("`case'") ("`s'") ("") (e(`s'))
    }
    display as text "`case': e(vce) = `e(vce)', e(vcetype) = `e(vcetype)', e(chi2type) = `e(chi2type)', e(wtype) = `e(wtype)'"
    display as text "  test statistic row of r(table): `stat'; df row: " el(`T', rownumb(`T', "df"), 1) "; e(df_r) = " e(df_r)
    display as text "  N = " e(N) ", N_clust = " e(N_clust) ", ll = " %21.0g e(ll) ", ll_0 = " %21.0g e(ll_0)
    display as text "  chi2(" e(df_m) ") = " %21.0g e(chi2) ", p = " e(p) ", r2_p = " %21.0g e(r2_p) ", iterations = " e(ic) ", converged = " e(converged)
end

* Record the current margins results: r(table) rows.
capture program drop post_margins
program define post_margins
    args case
    tempname T
    matrix `T' = r(table)
    local terms : colfullnames `T'
    local rows : rownames `T'
    local stat : word 3 of `rows'
    local k = colsof(`T')
    foreach q in b se pvalue ll ul {
        local i = rownumb(`T', "`q'")
        forvalues j = 1/`k' {
            local tj : word `j' of `terms'
            frame post bres ("`case'") ("`q'") ("`tj'") (`T'[`i', `j'])
        }
    }
    display as text "`case': r(N) = " r(N) ", test statistic row: `stat', df row: " el(`T', rownumb(`T', "df"), 1)
end

* Mata checks. All use the rows where touse == 1, with X = (x1, x2, d2, d3, 1)
* and the weight w when weighted. For the -i.f1- fits, the base column 1b.f1
* (always 0) is dropped from e(b) and e(V).
mata:
mata set matastrict off

real matrix bin_X() {
    real matrix X
    X = st_data(., ("x1", "x2", "d2", "d3"), "touse")
    return((X, J(rows(X), 1, 1)))
}

real colvector bin_w(real scalar weighted, real scalar n) {
    if (weighted) return(st_data(., "w", "touse"))
    return(J(n, 1, 1))
}

// e(b) and e(V) without the base column of i.f1 (column 3) when present.
// b and V are outputs, so they are untyped: the caller passes new variables.
void bin_bV(b, V) {
    real rowvector bf
    real matrix Vf
    bf = st_matrix("e(b)")
    Vf = st_matrix("e(V)")
    if (cols(bf) == 6) {
        b = bf[(1, 2, 4, 5, 6)]'
        V = Vf[(1, 2, 4, 5, 6), (1, 2, 4, 5, 6)]
    }
    else {
        b = bf'
        V = Vf
    }
}

// (b), (c): recompute e(V) from candidate formulas, and the model test
void bin_check(string scalar model, string scalar se, real scalar weighted)
{
    y = st_data(., "ybin", "touse")
    X = bin_X()
    n = rows(X)
    k = cols(X)
    w = bin_w(weighted, n)
    bin_bV(b, eV)
    xb = X * b
    if (model == "logit") {
        p = invlogit(xb)
        g = y - p
        Hobs = cross(X, w :* p :* (1 :- p), X)
        Hexp = Hobs
    }
    else {
        P = normal(xb)
        f = normalden(xb)
        g = y :* (f :/ P) - (1 :- y) :* (f :/ (1 :- P))
        Hobs = cross(X, w :* g :* (g + xb), X)
        Hexp = cross(X, w :* (f :^ 2) :/ (P :* (1 :- P)), X)
    }
    Vo = invsym(Hobs)
    Ve = invsym(Hexp)
    sc = X :* (w :* g)
    printf("{txt}bin_check(%s, %s, weighted = %g): n = %g, k = %g\n", model, se, weighted, n, k)
    printf("  max |score sum| = %9.3e (first-order condition)\n", max(abs(colsum(sc))))
    if (se == "oim") {
        printf("  mreldif(inv(observed information), e(V)) = %9.3e\n", mreldif(Vo, eV))
        printf("  mreldif(inv(expected information), e(V)) = %9.3e\n", mreldif(Ve, eV))
        V = eV
    }
    else if (se == "robust") {
        M = cross(sc, sc)
        V1 = Vo * M * Vo
        printf("  observed-information bread, multiplier 1:       mreldif = %9.3e\n", mreldif(V1, eV))
        printf("  observed-information bread, multiplier n/(n-1): mreldif = %9.3e\n", mreldif(n / (n - 1) * V1, eV))
        printf("  observed-information bread, multiplier n/(n-k): mreldif = %9.3e\n", mreldif(n / (n - k) * V1, eV))
        printf("  expected-information bread, multiplier n/(n-1): mreldif = %9.3e\n", mreldif(n / (n - 1) * Ve * M * Ve, eV))
        V = eV
    }
    else {
        info = panelsetup(st_data(., "cluster_id", "touse"), 1)
        G = rows(info)
        S = J(G, k, .)
        for (j = 1; j <= G; j++) S[j, .] = colsum(panelsubmatrix(sc, j, info))
        M = cross(S, S)
        V1 = Vo * M * Vo
        printf("  G = %g\n", G)
        printf("  multiplier 1:                       mreldif = %9.3e\n", mreldif(V1, eV))
        printf("  multiplier G/(G-1):                 mreldif = %9.3e\n", mreldif(G / (G - 1) * V1, eV))
        printf("  multiplier G/(G-1) (n-1)/(n-k):     mreldif = %9.3e\n", mreldif(G / (G - 1) * (n - 1) / (n - k) * V1, eV))
        printf("  expected bread, multiplier G/(G-1): mreldif = %9.3e\n", mreldif(G / (G - 1) * Ve * M * Ve, eV))
        V = eV
    }
    s = (1, 2, 3, 4)
    wald = b[s]' * invsym(V[s, s]) * b[s]
    printf("  Wald chi2(4) from e(V) = %21.0g; e(chi2) = %21.0g (%s)\n", wald, st_numscalar("e(chi2)"), st_global("e(chi2type)"))
    printf("  LR = 2 (ll - ll_0) = %21.0g\n", 2 * (st_numscalar("e(ll)") - st_numscalar("e(ll_0)")))
}

// (e): AMEs and discrete changes, and their delta-method V, against margins
void ame_check(string scalar model, real scalar weighted, string scalar mbname, string scalar mVname)
{
    X = bin_X()
    n = rows(X)
    w = bin_w(weighted, n)
    W = sum(w)
    bin_bV(b, V)
    xb = X * b
    if (model == "logit") {
        F = invlogit(xb)
        f = F :* (1 :- F)
        fp = f :* (1 :- 2 :* F)
    }
    else {
        f = normalden(xb)
        fp = -xb :* f
    }
    ame = J(4, 1, .)
    Jm = J(4, 5, 0)
    for (j = 1; j <= 2; j++) {
        ame[j] = sum(w :* f) * b[j] / W
        e = J(1, 5, 0)
        e[j] = 1
        Jm[j, .] = (sum(w :* f) / W) * e + b[j] * colsum(w :* fp :* X) / W
    }
    X0 = X
    X0[., 3] = J(n, 1, 0)
    X0[., 4] = J(n, 1, 0)
    for (l = 3; l <= 4; l++) {
        Xl = X0
        Xl[., l] = J(n, 1, 1)
        x0 = X0 * b
        x1 = Xl * b
        if (model == "logit") {
            F1 = invlogit(x1); F0 = invlogit(x0)
            f1 = F1 :* (1 :- F1); f0 = F0 :* (1 :- F0)
        }
        else {
            F1 = normal(x1); F0 = normal(x0)
            f1 = normalden(x1); f0 = normalden(x0)
        }
        ame[l] = sum(w :* (F1 - F0)) / W
        Jm[l, .] = (colsum(w :* f1 :* Xl) - colsum(w :* f0 :* X0)) / W
    }
    Va = Jm * V * Jm'
    keep = (1, 2, 4, 5)
    mb = st_matrix(mbname)[keep]'
    mV = st_matrix(mVname)[keep, keep]
    printf("{txt}ame_check(%s, weighted = %g): mreldif(AME, margins) = %9.3e, mreldif(J V J', margins V) = %9.3e\n", model, weighted, mreldif(ame, mb), mreldif(Va, mV))
}

// (g): odds ratios from the coefficient table
void or_check(string scalar tc, string scalar to)
{
    C = st_matrix(tc)
    O = st_matrix(to)
    j = selectindex(C[2, .] :< .)
    printf("{txt}or_check: mreldif(OR, exp(b)) = %9.3e\n", mreldif(O[1, j], exp(C[1, j])))
    printf("  mreldif(SE(OR), exp(b) se(b)) = %9.3e\n", mreldif(O[2, j], exp(C[1, j]) :* C[2, j]))
    printf("  mreldif(CI(OR), exp(CI(b))) = %9.3e (lower), %9.3e (upper)\n", mreldif(O[5, j], exp(C[5, j])), mreldif(O[6, j], exp(C[6, j])))
    printf("  mreldif(z) = %9.3e, mreldif(p) = %9.3e\n", mreldif(O[3, j], C[3, j]), mreldif(O[4, j], C[4, j]))
}
end

use "validation/data/sim_ols_pw.dta", clear
assert _N == 2000
_pctile y, p(70)
local cut = r(r1)
display "70th percentile of y: " %21.0g `cut'
generate byte ybin = y > `cut'
generate byte d2 = f1 == 2
generate byte d3 = f1 == 3
summarize ybin
tabulate f1 ybin, row
save "`outdir'/12_sim_binary.dta", replace

* (a)-(c) Inference, multipliers, LR and Wald tests ---------------------------
display as text _n "Parts a-c: logit and probit, unweighted, under oim, robust and cluster"
foreach m in logit probit {
    foreach v in oim robust cluster {
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        `m' ybin x1 x2 i.f1, vce(`vce')
        post_fit "`m'_`v'"
        quietly `m' ybin x1 x2 d2 d3, vce(`vce')
        capture drop touse
        generate byte touse = e(sample)
        mata: bin_check("`m'", "`v'", 0)
    }
}

* (d) Probability weights -----------------------------------------------------
display as text _n "Part d: [pweight=w]"
foreach m in logit probit {
    display as text _n "-- `m', [pweight=w], vce(oim)"
    capture noisily `m' ybin x1 x2 i.f1 [pweight=w], vce(oim)
    display as text "return code: " _rc
    display as text _n "-- `m', [pweight=w], no vce() option"
    `m' ybin x1 x2 i.f1 [pweight=w]
    display as text "e(vce) = `e(vce)', e(vcetype) = `e(vcetype)'"
    foreach v in robust cluster {
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        `m' ybin x1 x2 i.f1 [pweight=w], vce(`vce')
        post_fit "`m'_pw_`v'"
        quietly `m' ybin x1 x2 d2 d3 [pweight=w], vce(`vce')
        capture drop touse
        generate byte touse = e(sample)
        mata: bin_check("`m'", "`v'", 1)
    }
}

* (e) margins, dydx(*) ------------------------------------------------------------
display as text _n "Part e: margins, dydx(*)"
foreach m in logit probit {
    foreach spec in oim robust cluster pw_robust pw_cluster {
        local wt = cond(substr("`spec'", 1, 3) == "pw_", "[pweight=w]", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        quietly `m' ybin x1 x2 i.f1 `wt', vce(`vce')
        capture drop touse
        generate byte touse = e(sample)
        margins, dydx(*)
        post_margins "`m'_`spec'_ame"
        matrix mb = r(b)
        matrix mV = r(V)
        mata: ame_check("`m'", "`wt'" != "", "mb", "mV")
    }
}

* (f) margins, dydx(*) atmeans, and margins f1 --------------------------------
display as text _n "Part f: atmeans and predictive margins"
foreach m in logit probit {
    foreach spec in oim pw_cluster {
        local wt = cond("`spec'" == "pw_cluster", "[pweight=w]", "")
        local vce = cond("`spec'" == "pw_cluster", "cluster cluster_id", "oim")
        quietly `m' ybin x1 x2 i.f1 `wt', vce(`vce')
        margins, dydx(*) atmeans
        post_margins "`m'_`spec'_mem"
        margins f1
        post_margins "`m'_`spec'_pm"
    }
}

* (g) logit, or ----------------------------------------------------------------
display as text _n "Part g: odds ratios"
foreach spec in oim pw_cluster {
    local wt = cond("`spec'" == "pw_cluster", "[pweight=w]", "")
    local vce = cond("`spec'" == "pw_cluster", "cluster cluster_id", "oim")
    quietly logit ybin x1 x2 i.f1 `wt', vce(`vce')
    matrix Tc = r(table)
    logit, or
    matrix To = r(table)
    post_fit "logit_`spec'_or"
    mata: or_check("Tc", "To")
}

* (h) Perfect prediction and an outcome that does not vary --------------------
display as text _n "Part h: perfect prediction"
preserve
* A fourth factor level holding only events
generate byte f4 = f1
replace f4 = 4 if ybin == 1 & x1 > 1.5
label define f4l 1 "Low income" 2 "Middle income" 3 "High income" 4 "Events only"
label values f4 f4l
tabulate f4 ybin
foreach m in logit probit {
    display as text _n "-- `m' with a factor level that predicts success perfectly"
    capture noisily `m' ybin x1 x2 i.f4
    display as text "return code: " _rc ", e(N) = " e(N)
}
* A continuous covariate that separates the outcome completely
set seed 20261027
generate double xsep = ybin + 0.5 * runiform()
* A continuous covariate that separates it quasi-completely: every event has
* xquasi >= 1, every non-event has xquasi <= 1, and both classes have rows at
* exactly 1 (those with x1 > 1)
generate double xquasi = cond(x1 > 1, 1, cond(ybin == 1, 1 + runiform(), runiform()))
foreach m in logit probit {
    display as text _n "-- `m' with complete separation by a continuous covariate"
    capture noisily `m' ybin x1 xsep
    display as text "return code: " _rc
    display as text _n "-- `m' with quasi-complete separation by a continuous covariate"
    capture noisily `m' ybin x1 x2 xquasi
    display as text "return code: " _rc ", e(N) = " e(N)
}
* An outcome that does not vary
generate byte yconst = 1
foreach m in logit probit {
    display as text _n "-- `m' with an outcome that does not vary"
    capture noisily `m' yconst x1 x2
    display as text "return code: " _rc
}
restore

* (i) The outcome coding rule ---------------------------------------------------
display as text _n "Part i: outcomes coded 0/1/2 and 1/2"
preserve
generate byte y012 = ybin + (ybin == 1 & x1 > 1)
generate byte y12 = ybin + 1
tabulate y012
foreach m in logit probit {
    quietly `m' ybin x1 x2 i.f1
    matrix b01 = e(b)
    display as text _n "-- `m' with y012"
    capture noisily `m' y012 x1 x2 i.f1
    display as text "return code: " _rc
    if _rc == 0 {
        matrix b012 = e(b)
        display as text "mreldif(b with y012, b with ybin) = " %9.3e mreldif(b012, b01)
    }
    display as text _n "-- `m' with y12"
    capture noisily `m' y12 x1 x2 i.f1
    display as text "return code: " _rc
}
restore

* (j) Convergence -----------------------------------------------------------------
display as text _n "Part j: convergence"
display as text "c(maxiter) = " c(maxiter)
foreach m in logit probit {
    quietly `m' ybin x1 x2 i.f1
    matrix bdef = e(b)
    matrix Vdef = e(V)
    local lldef = e(ll)
    display as text "`m' default: e(ic) = " e(ic) ", e(converged) = " e(converged) ", e(technique) = `e(technique)'"
    capture quietly `m' ybin x1 x2 i.f1, tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)
    local rc = _rc
    display as text "`m' tight tolerances: return code " `rc'
    if `rc' == 0 {
        matrix btight = e(b)
        matrix Vtight = e(V)
        display as text "`m' tight: e(ic) = " e(ic) ", e(converged) = " e(converged)
        display as text "  default against tight: mreldif(b) = " %9.3e mreldif(bdef, btight) ", mreldif(V) = " %9.3e mreldif(Vdef, Vtight) ", reldif(ll) = " %9.3e reldif(`lldef', e(ll))
    }
}

* (k) estat classification, lroc, estat ic -------------------------------------
display as text _n "Part k: classification, ROC and information criteria"
foreach m in logit probit {
    foreach spec in oim cluster pw_robust {
        local wt = cond("`spec'" == "pw_robust", "[pweight=w]", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        display as text _n "-- `m', `spec'"
        quietly `m' ybin x1 x2 i.f1 `wt', vce(`vce')
        local ll = e(ll)
        local N = e(N)
        local k = e(rank)
        capture noisily estat classification
        display as text "estat classification return code: " _rc
        if _rc == 0 {
            display as text "  r(P_corr) = " %21.0g r(P_corr) ", r(P_p1) = " %21.0g r(P_p1) ", r(P_n0) = " %21.0g r(P_n0)
        }
        capture noisily lroc, nograph
        display as text "lroc return code: " _rc
        if _rc == 0 {
            display as text "  r(area) = " %21.0g r(area) ", r(N) = " r(N)
        }
        capture noisily estat ic
        display as text "estat ic return code: " _rc
        if _rc == 0 {
            matrix S = r(S)
            display as text "  AIC = " %21.0g S[1, 5] " (-2 ll + 2 k = " %21.0g -2 * `ll' + 2 * `k' ")"
            display as text "  BIC = " %21.0g S[1, 6] " (-2 ll + k ln N = " %21.0g -2 * `ll' + `k' * ln(`N') ")"
        }
    }
}

* Hand checks of the classification table and AUC, unweighted logit
quietly logit ybin x1 x2 i.f1
predict double phat, pr
generate byte yhat = phat >= 0.5
tabulate yhat ybin
quietly estat classification
display as text "estat classification: correctly classified " %9.4f r(P_corr) "%, sensitivity " %9.4f r(P_p1) "%, specificity " %9.4f r(P_n0) "%"
quietly count if yhat == ybin
display as text "by hand (phat >= 0.5): correctly classified " %9.4f 100 * r(N) / _N "%"
quietly lroc, nograph
display as text "lroc area = " %21.0g r(area)
quietly roctab ybin phat
display as text "roctab area = " %21.0g r(area)

frame bres: save "`outdir'/12_stata_binary_results.dta", replace

display "12_stata_binary_behavior.do finished"
log close bin
