* 28_stata_multinomial_behavior.do
*
* Exploratory, for version 0.5 (multinomial outcomes, Phase M0): how Stata's
* -mlogit- parameterizes the model and treats the outcome's values, its
* robust and clustered multipliers, inference and model tests, probability
* weights, margins, relative risk ratios and information criteria, the two
* tests (a predictor's coefficients across equations; combining two
* outcomes), perfect prediction and nonexistence, and convergence; and how
* -mprobit- parameterizes, integrates and converges. Nothing it writes is a
* reference file.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\28_stata_multinomial_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: SPost13 (-mlogtest-) from
* the ado folder (RAIDERMETRICS_STATA_ADO, by default
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado;
* validation/stata_ado_lib.do), put
* first on the ado-path with adopath ++ (the owner's PLUS holds another copy). SPost13 is
* installed there by the setup in ORDINAL_SPEC.md ("Installing the commands
* on a new machine"), never by a do-file; this one stops if it is missing.
* The log records -which- for each command used, with its version line and
* path, and the do-file stops unless mlogtest is read from the tools folder.
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  validation/output/28_stata_multinomial_behavior.log
*         validation/output/28_sim_multinomial.dta         the data with y4 and
*                                                          the edge variables
*         validation/output/28_stata_multinomial_results.dta  long form: case,
*                                                          quantity, term, value,
*                                                          strvalue
*         validation/output/28_stata_multinomial_edge.dta  part h, in the form
*                                                          of script 21's file
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* The outcome y4 has four unordered categories, labeled Car, Bus, Train and
* Walk (codes 1 to 4), drawn from a multinomial logit on x1, x2 and f1 with
* the cluster copula of the binary Monte Carlo (rho = 0.3): each row's
* uniform U = normal(sqrt(.3) a_g + sqrt(.7) e_i) is exactly uniform, and
* y4 = j when U falls in the j-th of the four consecutive intervals of
* widths P_1, ..., P_4, so P(y4 = j | x) = P_j exactly. The intercepts are
* solved before the draw so that the mean probabilities are 0.40, 0.25,
* 0.20 and 0.15. Seeds (Stata's generator): 35261027 for the outcome,
* 35261028 for the edge variables, 35261029 for mlogtest's Small-Hsiao test.
* None is a seed of an earlier script (Stata: 20261027, 20261029, 20261030;
* R: the blocks listed in MULTINOMIAL_SPEC.md, Section 4).
*
* Models: y4 on x1, x2 and f1, with f1 entered as the dummies d2 and d3 (for
* the Mata checks) or as i.f1 (for margins and the tests).
*
* Parts
*   a  parameterization; the default base and baseoutcome(); non-integer,
*      non-consecutive, negative and labeled outcome values; the number of
*      categories; rrr
*   b  robust and clustered multipliers (Mata)
*   c  z or t inference; LR or Wald model test, and its df
*   d  probability weights with each vce() option; the likelihood label;
*      pseudo R2
*   e  margins: every outcome, sums across outcomes, discrete changes,
*      atmeans, margins f1; with weights and clustering
*   f  estat ic, weighted and unweighted
*   g  the two tests (test, lrtest, SPost13's mlogtest), and mlogtest's IIA
*      options (for the documentation only)
*   h  perfect prediction and nonexistence (script 21's machinery)
*   i  convergence: default tolerances against 1e-14
*   j  mprobit: parameterization, base, probitparam, vce, weights, margins,
*      ml method, precision
*   k  mprobit's intpoints()
*   l  mprobit's time per fit

version 19
clear all
set more off
* Lines up to 255 characters are not wrapped, so messages are logged whole
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

local outdir : env RAIDERMETRICS_REF_DIR
if "`outdir'" == "" local outdir "validation/output"
local outdir = subinstr("`outdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/28_stata_multinomial_behavior.log", replace text name(mn)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tight tolerances: `TOL'"

* ---------------------------------------------------------------- packages
include "validation/stata_ado_lib.do"
capture confirm file "`adodir'/m/mlogtest.ado"
if _rc {
    display as error "SPost13 is missing from `adodir'."
    display as error "Install it there as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
    exit 601
}
which mlogit
which mprobit
which mlogtest
quietly findfile mlogtest.ado
display as text "  mlogtest is read from `r(fn)'"
assert strpos(subinstr("`r(fn)'", "\", "/", .), "`adodir'") == 1

* ------------------------------------------------------------------ results
capture frame drop mres
frame create mres str40 case str24 quantity str80 term double value str244 strvalue

capture program drop rpost
program define rpost
    args case quantity term value strvalue
    frame post mres ("`case'") ("`quantity'") ("`term'") (`value') (`"`strvalue'"')
end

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
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if `i' < . {
            forvalues j = 1/`k' {
                local tj : word `j' of `terms'
                frame post mres ("`case'") ("`q'") ("`tj'") (`T'[`i', `j']) ("")
            }
        }
    }
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p k_out k_eq rank ic converged baseout ibaseout {
        capture frame post mres ("`case'") ("`s'") ("") (e(`s')) ("")
    }
    foreach s in cmd vce vcetype chi2type wtype ml_method technique user {
        frame post mres ("`case'") ("`s'") ("") (.) ("`e(`s')'")
    }
    display as text "`case': e(cmd) = `e(cmd)', e(vce) = `e(vce)', e(vcetype) = `e(vcetype)', e(chi2type) = `e(chi2type)', e(wtype) = `e(wtype)'"
    display as text "  test statistic row of r(table): `stat'; df row: " el(`T', rownumb(`T', "df"), 1) "; e(df_r) = " e(df_r)
    display as text "  N = " e(N) ", N_clust = " e(N_clust) ", k_out = " e(k_out) ", baseout = " e(baseout) " (ibaseout " e(ibaseout) ")" ///
        ", ll = " %21.0g e(ll) ", ll_0 = " %21.0g e(ll_0)
    display as text "  chi2(" e(df_m) ") = " %21.0g e(chi2) ", p = " e(p) ", r2_p = " %21.0g e(r2_p) ", iterations = " e(ic) ", converged = " e(converged)
end

* Record the current margins results: r(table) rows and the column stripe.
capture program drop post_margins
program define post_margins
    args case
    tempname T
    matrix `T' = r(table)
    local terms : colfullnames `T'
    local rows : rownames `T'
    local stat : word 3 of `rows'
    local k = colsof(`T')
    foreach q in b se pvalue {
        local i = rownumb(`T', "`q'")
        forvalues j = 1/`k' {
            local tj : word `j' of `terms'
            frame post mres ("`case'") ("`q'") ("`tj'") (`T'[`i', `j']) ("")
        }
    }
    display as text "`case': r(N) = " r(N) ", columns = `k', test statistic row: `stat'"
    display as text "  columns: `terms'"
end

* Post a test's r(chi2), r(df), r(p) (or r(F) and its df, if that is what it left)
capture program drop post_test
program define post_test
    args case
    foreach s in chi2 df p F df_r drop {
        capture frame post mres ("`case'") ("`s'") ("") (r(`s')) ("")
    }
    display as text "`case': chi2(" r(df) ") = " %21.0g r(chi2) ", p = " %21.0g r(p) ", F = " r(F) ", dropped = " r(drop)
end

* Post every matrix an r-class command left in r(), element by element
capture program drop post_rmats
program define post_rmats
    args case
    local mats : r(matrices)
    foreach m of local mats {
        tempname M
        matrix `M' = r(`m')
        local rn : rownames `M'
        local cn : colnames `M'
        forvalues i = 1/`=rowsof(`M')' {
            forvalues j = 1/`=colsof(`M')' {
                local a : word `i' of `rn'
                local b : word `j' of `cn'
                frame post mres ("`case'") ("`m'") ("`a'|`b'") (`M'[`i', `j']) ("")
            }
        }
        display as text "`case': r(`m')"
        matlist `M', format(%14.0g)
    }
end

* Run the command line `0' with a temporary text log, and record the lines
* of its output that carry the likelihood label, the pseudo R2 and the model
* test (not iteration lines), as quoted. Reading the log clears r(), so the
* command's r(table) is copied first and returned, for post_fit
capture program drop lablines
program define lablines, rclass
    gettoken case 0 : 0
    tempfile lf
    tempname RT
    quietly log using "`lf'.log", text name(lab) replace
    noisily `0'
    matrix `RT' = r(table)
    quietly log close lab
    tempname fh
    local k = 0
    file open `fh' using "`lf'.log", read text
    file read `fh' line
    while r(eof) == 0 {
        local t = strtrim(`"`macval(line)'"')
        if !ustrregexm(`"`macval(t)'"', "^Iteration") & ustrregexm(`"`macval(t)'"', "(likelihood|Pseudo R2|chi2\(|Prob > chi2|Number of obs|Std\. err\.|Note:|NOTE:|_cons estimates)") {
            local ++k
            local t = usubstr(subinstr(`"`macval(t)'"', `"""', "'", .), 1, 244)
            frame post mres ("`case'") ("line`k'") ("") (.) (`"`macval(t)'"')
        }
        file read `fh' line
    }
    file close `fh'
    erase "`lf'.log"
    return matrix table = `RT'
end

* -------------------------------------------------------------------- data
use "validation/data/sim_ols_pw.dta", clear
generate long row = _n
assert cluster_id[_n] >= cluster_id[_n - 1] if _n > 1
generate byte d2 = f1 == 2
generate byte d3 = f1 == 3
summarize x1 x2 w
tabulate f1

* The design: outcome 1 (Car) is the base; slopes of x1, x2, Middle, High
* for Bus, Train and Walk
matrix Bdes = (0.50, -0.30, 0.80 \ -0.40, 0.50, 0.30 \ 0.30, 0.50, -0.30 \ 0.60, -0.40, 0.40)
matrix target = (0.40, 0.25, 0.20, 0.15)

mata:
mata set matastrict off
X = st_data(., ("x1", "x2", "d2", "d3"))
Bd = st_matrix("Bdes")
tg = st_matrix("target")
a = ln(tg[2..4] :/ tg[1])
for (it = 1; it <= 200; it++) {
    E = J(rows(X), 1, 0), (X * Bd :+ a)
    P = exp(E :- rowmax(E))
    P = P :/ rowsum(P)
    m = mean(P)
    a = a + ln(tg[2..4] :/ m[2..4]) :- ln(tg[1] / m[1])
}
E = J(rows(X), 1, 0), (X * Bd :+ a)
P = exp(E :- rowmax(E))
P = P :/ rowsum(P)
printf("intercepts solved: %12.8f %12.8f %12.8f; mean probabilities %8.6f %8.6f %8.6f %8.6f\n", a[1], a[2], a[3], mean(P)[1], mean(P)[2], mean(P)[3], mean(P)[4])
st_matrix("Ades", a)
st_store(., st_addvar("double", ("P1", "P2", "P3", "P4")), P)
end

* The copula: a_g first (one per cluster, in cluster order), then e_i (row
* order), so the draws do not depend on anything but the seed
set seed 35261027
sort cluster_id row
by cluster_id: generate double a_g = rnormal() if _n == 1
by cluster_id: replace a_g = a_g[1]
sort row
generate double e_i = rnormal()
generate double U = normal(sqrt(0.3) * a_g + sqrt(0.7) * e_i)
generate byte y4 = 1 + (U > P1) + (U > P1 + P2) + (U > P1 + P2 + P3)
label define mode 1 "Car" 2 "Bus" 3 "Train" 4 "Walk"
label values y4 mode
tabulate y4
tabulate y4 f1, column nofreq
quietly tabulate cluster_id y4, matcell(CT)
mata: CT = st_matrix("CT"); printf("rows per category in each cluster: min %g, max %g; clusters with an empty category: %g\n", min(CT), max(CT), sum(rowmin(CT) :== 0))

* ======================================================= (a) parameterization
display as text _n "==== (a) parameterization, base outcome, outcome values, categories, rrr"

* The Mata machinery: theta as e(b), one equation per outcome in the order of
* e(out), kp coefficients each (the columns of X, constant last); P_ij =
* exp(x_i'b_j) / sum_m exp(x_i'b_m), with b_base = 0
mata:
real matrix mn_B(real rowvector b, real scalar J) {
    return(rowshape(b, J)')
}

real matrix mn_P(real matrix X, real matrix B) {
    real matrix E
    E = X * B
    E = exp(E :- rowmax(E))
    return(E :/ rowsum(E))
}

real scalar mn_ll(real matrix X, real matrix B, real colvector yp, real colvector w) {
    real matrix P
    P = mn_P(X, B)
    return(sum(w :* ln(rowsum(P :* ((yp * J(1, cols(P), 1)) :== (1..cols(P)))))))
}

// Scores of the non-base equations eqs, in the order of e(b)
real matrix mn_S(real matrix X, real matrix B, real colvector yp, real colvector w, real rowvector eqs) {
    real matrix P, Y, S
    real scalar kp, c
    P = mn_P(X, B)
    Y = ((yp * J(1, cols(P), 1)) :== (1..cols(P)))
    kp = cols(X)
    S = J(rows(X), kp * cols(eqs), .)
    for (c = 1; c <= cols(eqs); c++) S[., ((c - 1) * kp + 1)..(c * kp)] = X :* (w :* (Y[., eqs[c]] - P[., eqs[c]]))
    return(S)
}

// The information (minus the Hessian) of the non-base equations
real matrix mn_H(real matrix X, real matrix B, real colvector w, real rowvector eqs) {
    real matrix P, H
    real scalar kp, q, r, c
    real colvector v
    P = mn_P(X, B)
    kp = cols(X)
    q = cols(eqs)
    H = J(kp * q, kp * q, 0)
    for (r = 1; r <= q; r++) {
        for (c = 1; c <= q; c++) {
            v = w :* P[., eqs[r]] :* ((eqs[r] == eqs[c]) :- P[., eqs[c]])
            H[((r - 1) * kp + 1)..(r * kp), ((c - 1) * kp + 1)..(c * kp)] = cross(X, v, X)
        }
    }
    return(H)
}

// The data of the current fit: X (with a constant), the outcome's position
// in e(out), the weights and the cluster ids, over e(sample)
void mn_data(string scalar yv, string scalar xv, string scalar wv, string scalar cv, X, yp, w, cl) {
    real rowvector out
    real colvector y
    st_view(y, ., yv, "touse")
    X = st_data(., tokens(xv), "touse"), J(rows(y), 1, 1)
    out = st_matrix("e(out)")
    yp = rowsum(((y * J(1, cols(out), 1)) :== out) :* (1..cols(out)))
    w = (wv == "" ? J(rows(y), 1, 1) : st_data(., wv, "touse"))
    cl = (cv == "" ? (1::rows(y)) : st_data(., cv, "touse"))
}

// e(b) and e(V) of the non-base equations, with the base inserted if e(b)
// lacks it
void mn_eb(real scalar kp, B, Vsub, eqs) {
    real rowvector b, keep
    real scalar nJ, ib, j, c
    real matrix V
    nJ = st_numscalar("e(k_out)")
    ib = st_numscalar("e(ibaseout)")
    b = st_matrix("e(b)")
    V = st_matrix("e(V)")
    if (cols(b) == nJ * kp) {
        keep = J(1, 0, .)
        for (j = 1; j <= nJ; j++) if (j != ib) keep = keep, ((j - 1) * kp + 1)..(j * kp)
        B = mn_B(b, nJ)
        Vsub = V[keep, keep]
    }
    else {
        assert(cols(b) == (nJ - 1) * kp)
        B = J(kp, nJ, 0)
        c = 0
        for (j = 1; j <= nJ; j++) {
            if (j != ib) {
                c = c + 1
                B[., j] = b[((c - 1) * kp + 1)..(c * kp)]'
            }
        }
        Vsub = V
    }
    eqs = J(1, 0, .)
    for (j = 1; j <= nJ; j++) if (j != ib) eqs = eqs, j
}
end

* The fit, and the formula's log likelihood at Stata's estimate
mlogit y4 x1 x2 d2 d3
post_fit a_mlogit
matrix list e(out)
display as text "  e(b) has " colsof(e(b)) " columns for " e(k_out) " outcomes and " e(k_eq) " equations"
display as text "  column stripe: `: colfullnames e(b)'"
generate byte touse = e(sample)
mata:
X = .; yp = .; w = .; cl = .; B = .; Vs = .; eqs = .; mn_data("y4", "x1 x2 d2 d3", "", "", X, yp, w, cl)
mn_eb(cols(X), B, Vs, eqs)
ll = mn_ll(X, B, yp, w)
g = colsum(mn_S(X, B, yp, w, eqs))
printf("  formula ll %21.15g against e(ll) %21.15g: reldif %9.3e; max |score sum| %9.3e\n", ll, st_numscalar("e(ll)"), reldif(ll, st_numscalar("e(ll)")), max(abs(g)))
printf("  inverse information against e(V): mreldif %9.3e\n", mreldif(invsym(mn_H(X, B, w, eqs)), Vs))
st_numscalar("A_LLDIF", reldif(ll, st_numscalar("e(ll)")))
end
rpost a_formula ll_reldif "" scalar(A_LLDIF)
* Signs: raising x1 by 1 moves the mean P(Walk); its coefficient is positive
quietly predict double p_w0, outcome(4)
summarize p_w0
preserve
replace x1 = x1 + 1
quietly predict double p_w1, outcome(4)
summarize p_w1
restore
drop p_w0 touse

* The default base: the most frequent outcome (made code 3 here), against
* the first; baseoutcome() by value
generate byte y_perm = cond(y4 == 1, 3, cond(y4 == 2, 1, cond(y4 == 3, 2, 4)))
tabulate y_perm
quietly mlogit y_perm x1 x2 i.f1
display as text "  y_perm: e(baseout) = " e(baseout) ", e(ibaseout) = " e(ibaseout)
rpost a_perm_default baseout "" e(baseout)
quietly mlogit y4 x1 x2 i.f1
display as text "  y4: e(baseout) = " e(baseout)
rpost a_y4_default baseout "" e(baseout)
quietly mlogit y4 x1 x2 i.f1, baseoutcome(1)
matrix b_y4 = e(b)
scalar ll_y4 = e(ll)
quietly mlogit y4 x1 x2 i.f1, baseoutcome(3)
display as text "  y4, baseoutcome(3): e(baseout) = " e(baseout) "; ll " %21.15g e(ll) " against base 1 " %21.15g ll_y4
rpost a_base3 ll_reldif "" reldif(e(ll),ll_y4)
* Car against Train with base 3 is minus Train's coefficients with base 1
display as text "  [Car]x1 with base Train = " %21.15g _b[Car:x1] " ; minus [Train]x1 with base Car = " %21.15g -el(b_y4, 1, colnumb(b_y4, "Train:x1"))
* baseoutcome() names a value, not a position
capture noisily mlogit y_perm x1 x2 i.f1, baseoutcome(9)
rpost a_base_bad rc "" _rc

* Outcome values: non-integer, non-consecutive, negative, labeled or not.
* Each fit with the base at category 1's value; e(b) against y4's
generate double y_half = y4 / 2 + 0.25
generate int y_gap = y4^2
generate int y_neg = y4 - 3
generate byte y_nolab = y4
foreach v in y_half y_gap y_neg y_nolab {
    quietly summarize `v' if y4 == 1
    local b1 = r(min)
    capture noisily mlogit `v' x1 x2 i.f1, baseoutcome(`b1')
    local rc = _rc
    rpost a_values_`v' rc "" `rc'
    if `rc' == 0 {
        matrix list e(out)
        matrix bv = e(b)
        display as text "  `v': mreldif of e(b) to y4's = " mreldif(bv, b_y4) "; equation names: `: coleq e(b)'"
        rpost a_values_`v' b_mreldif "" mreldif(bv,b_y4)
        rpost a_values_`v' eqnames "" . "`: coleq e(b)'"
    }
}

* The number of categories: y cut into J groups, on x1 only
foreach J in 25 50 51 60 120 {
    capture drop y_many
    quietly egen y_many = cut(y), group(`J')
    timer clear 1
    timer on 1
    capture noisily mlogit y_many x1
    local rc = _rc
    timer off 1
    quietly timer list 1
    display as text "  `J' categories: rc = `rc', k_out = " e(k_out) ", converged = " e(converged) ", " r(t1) " s"
    rpost a_many_`J' rc "" `rc'
    rpost a_many_`J' k_out "" e(k_out)
    rpost a_many_`J' seconds "" r(t1)
}
capture drop y_many

* rrr: exp(b), its SE, and what happens to _cons
lablines a_rrr mlogit y4 x1 x2 i.f1, rrr
post_fit a_rrr
quietly mlogit y4 x1 x2 i.f1
matrix T0 = r(table)
display as text "  rrr: exp([Bus]x1) = " %21.15g exp(_b[Bus:x1]) ", se " %21.15g exp(_b[Bus:x1]) * _se[Bus:x1]
mlogit, rrr
matrix T1 = r(table)
display as text "  rrr table: [Bus]x1 " %21.15g T1[1, colnumb(T1, "Bus:x1")] ", se " %21.15g T1[2, colnumb(T1, "Bus:x1")] ///
    "; [Bus]_cons " %21.15g T1[1, colnumb(T1, "Bus:_cons")] " (exp " %21.15g exp(_b[Bus:_cons]) ")"
mata: Z0 = st_matrix("T0")[3..4, .]; Z1 = st_matrix("T1")[3..4, .]; k = selectindex(Z0[1, .] :< .); ///
    st_numscalar("A_ZP", mreldif(Z0[., k], Z1[., k])); printf("  z and p unchanged by rrr: mreldif %9.3e\n", st_numscalar("A_ZP"))
rpost a_rrr z_p_mreldif "" scalar(A_ZP)

* ===================================================== (b) the multipliers
display as text _n "==== (b) robust and clustered multipliers (Mata, observed information bread)"
capture program drop mult_check
program define mult_check
    args case wv
    local wexp ""
    if "`wv'" != "" local wexp "[pweight = `wv']"
    foreach vce in robust cluster {
        capture scalar drop M_1 M_n_n1 M_n_nk M_G_G1 M_G_G1_n1_nk
        if "`vce'" == "robust" quietly mlogit y4 x1 x2 d2 d3 `wexp', vce(robust)
        else quietly mlogit y4 x1 x2 d2 d3 `wexp', vce(cluster cluster_id)
        capture drop touse
        generate byte touse = e(sample)
        mata: mult_mata("`vce'", "`wv'")
        foreach c in 1 n_n1 n_nk G_G1 G_G1_n1_nk {
            capture rpost b_`case'_`vce' mreldif_`c' "" scalar(M_`c')
        }
        drop touse
    }
end
mata:
void mult_mata(string scalar vce, string scalar wv) {
    real matrix X, B, Vs, S, H, V, Sg, M
    real colvector yp, w, cl, G
    real rowvector eqs
    real scalar n, k, g, nG
    X = .; yp = .; w = .; cl = .; B = .; Vs = .; eqs = .; mn_data("y4", "x1 x2 d2 d3", wv, "cluster_id", X, yp, w, cl)
    mn_eb(cols(X), B, Vs, eqs)
    S = mn_S(X, B, yp, w, eqs)
    H = mn_H(X, B, w, eqs)
    V = invsym(H)
    n = rows(X)
    k = cols(S)
    if (vce == "robust") {
        M = V * cross(S, S) * V
        st_numscalar("M_1", mreldif(M, Vs))
        st_numscalar("M_n_n1", mreldif(M * n / (n - 1), Vs))
        st_numscalar("M_n_nk", mreldif(M * n / (n - k), Vs))
        printf("  robust (n = %g, k = %g): multiplier 1 %9.3e; n/(n-1) %9.3e; n/(n-k) %9.3e\n", n, k, mreldif(M, Vs), mreldif(M * n / (n - 1), Vs), mreldif(M * n / (n - k), Vs))
    }
    else {
        G = uniqrows(cl)
        nG = rows(G)
        Sg = J(nG, k, 0)
        for (g = 1; g <= nG; g++) Sg[g, .] = colsum(select(S, cl :== G[g]))
        M = V * cross(Sg, Sg) * V
        st_numscalar("M_1", mreldif(M, Vs))
        st_numscalar("M_G_G1", mreldif(M * nG / (nG - 1), Vs))
        st_numscalar("M_G_G1_n1_nk", mreldif(M * nG / (nG - 1) * (n - 1) / (n - k), Vs))
        printf("  clustered (G = %g, n = %g, k = %g): multiplier 1 %9.3e; G/(G-1) %9.3e; G/(G-1) (n-1)/(n-k) %9.3e\n", nG, n, k, mreldif(M, Vs), mreldif(M * nG / (nG - 1), Vs), mreldif(M * nG / (nG - 1) * (n - 1) / (n - k), Vs))
    }
}
end
mult_check unw ""
mult_check pw w

* ======================================================= (c) inference
display as text _n "==== (c) z or t; the model test under each vce()"
foreach vce in oim robust cluster {
    local opt "vce(`vce')"
    if "`vce'" == "cluster" local opt "vce(cluster cluster_id)"
    quietly mlogit y4 x1 x2 i.f1, `opt'
    post_fit c_`vce'
    * The Wald test of every slope in every equation, recomputed from e(V)
    quietly test x1 x2 2.f1 3.f1
    display as text "  test of all slopes: chi2(" r(df) ") = " %21.0g r(chi2) " against e(chi2) = " %21.0g e(chi2) " (`e(chi2type)')"
    rpost c_`vce' wald_all_slopes "" r(chi2)
    rpost c_`vce' wald_all_slopes_df "" r(df)
}

* ================================================= (d) probability weights
display as text _n "==== (d) probability weights with each vce()"
capture noisily mlogit y4 x1 x2 i.f1 [pweight = w], vce(oim)
rpost d_pw_oim rc "" _rc
lablines d_pw_none mlogit y4 x1 x2 i.f1 [pweight = w]
post_fit d_pw_none
lablines d_pw_robust mlogit y4 x1 x2 i.f1 [pweight = w], vce(robust)
post_fit d_pw_robust
lablines d_pw_cluster mlogit y4 x1 x2 i.f1 [pweight = w], vce(cluster cluster_id)
post_fit d_pw_cluster
lablines d_unw_oim mlogit y4 x1 x2 i.f1
lablines d_unw_robust mlogit y4 x1 x2 i.f1, vce(robust)
lablines d_unw_cluster mlogit y4 x1 x2 i.f1, vce(cluster cluster_id)
* The weighted null model: e(ll_0) against the closed form sum W_j ln(W_j / W)
quietly mlogit y4 x1 x2 i.f1 [pweight = w], vce(robust)
preserve
collapse (sum) W = w, by(y4)
quietly summarize W
generate double t = W * ln(W / r(sum))
quietly summarize t
display as text "  weighted ll_0: closed form " %21.15g r(sum)
restore
display as text "  e(ll_0) = " %21.15g e(ll_0)

* ================================================================ (e) margins
display as text _n "==== (e) margins"
capture program drop me_block
program define me_block
    args tag fitcmd
    quietly `fitcmd'
    display as text _n "-- `tag': `fitcmd'"
    * Every outcome by default?
    margins, dydx(*)
    post_margins e_`tag'_ame
    * Per outcome, and the sums across outcomes
    matrix SUM = J(1, 4, 0)
    forvalues j = 1/4 {
        quietly margins, dydx(*) predict(outcome(`j'))
        matrix MJ = r(b)
        if `j' == 1 local cn : colnames MJ
        matrix SUM = SUM + (MJ[1, "x1"], MJ[1, "x2"], MJ[1, "2.f1"], MJ[1, "3.f1"])
        matrix AME`j' = MJ
    }
    display as text "  per-outcome columns: `cn'"
    display as text "  sums across the four outcomes (x1, x2, 2.f1, 3.f1):"
    matrix list SUM, format(%10.3e)
    forvalues c = 1/4 {
        rpost e_`tag'_sum sum "`c'" SUM[1,`c']
    }
    * atmeans: the evaluation point
    margins, dydx(*) atmeans
    post_margins e_`tag'_mem
    matrix AT = r(at)
    matrix list AT
    local an : colnames AT
    forvalues c = 1/`=colsof(AT)' {
        local a : word `c' of `an'
        rpost e_`tag'_at at "`a'" AT[1,`c']
    }
    * Predictive margins by level of f1, every outcome
    margins f1
    post_margins e_`tag'_pm
end
me_block oim "mlogit y4 x1 x2 i.f1"
* The formulas: AME of x1, x2 (derivative) and 2.f1 (discrete change), and
* the MEM of x1 at the means with factor proportions, against margins
quietly mlogit y4 x1 x2 d2 d3
capture drop touse
generate byte touse = e(sample)
mata:
X = .; yp = .; w = .; cl = .; B = .; Vs = .; eqs = .; mn_data("y4", "x1 x2 d2 d3", "", "", X, yp, w, cl)
mn_eb(cols(X), B, Vs, eqs)
P = mn_P(X, B)
A = J(2, 4, .)
for (c = 1; c <= 2; c++) A[c, .] = mean(P :* (J(rows(P), 1, 1) * B[c, .] :- rowsum(P :* B[c, .])))
X1 = X; X1[., 3] = J(rows(X), 1, 1); X1[., 4] = J(rows(X), 1, 0)
X0 = X; X0[., 3] = J(rows(X), 1, 0); X0[., 4] = J(rows(X), 1, 0)
D2 = mean(mn_P(X1, B) - mn_P(X0, B))
xb = mean(X)
pb = mn_P(xb, B)
MEM = pb :* (B[1, .] :- rowsum(pb :* B[1, .]))
printf("  formula AMEs, x1: %13.10f %13.10f %13.10f %13.10f\n", A[1, 1], A[1, 2], A[1, 3], A[1, 4])
printf("  formula AMEs, x2: %13.10f %13.10f %13.10f %13.10f\n", A[2, 1], A[2, 2], A[2, 3], A[2, 4])
printf("  formula discrete change, 2.f1: %13.10f %13.10f %13.10f %13.10f\n", D2[1], D2[2], D2[3], D2[4])
printf("  formula MEM, x1 (factor proportions): %13.10f %13.10f %13.10f %13.10f\n", MEM[1], MEM[2], MEM[3], MEM[4])
st_matrix("AMEF", (A[1, .], A[2, .], D2, MEM))
end
matrix list AMEF, format(%15.12f)
forvalues c = 1/16 {
    rpost e_formula ame "`c'" AMEF[1,`c']
}
drop touse
me_block cluster "mlogit y4 x1 x2 i.f1, vce(cluster cluster_id)"
me_block pw_cluster "mlogit y4 x1 x2 i.f1 [pweight = w], vce(cluster cluster_id)"
* Weighted formula AMEs (weighted means)
quietly mlogit y4 x1 x2 d2 d3 [pweight = w], vce(cluster cluster_id)
generate byte touse = e(sample)
mata:
X = .; yp = .; w = .; cl = .; B = .; Vs = .; eqs = .; mn_data("y4", "x1 x2 d2 d3", "w", "cluster_id", X, yp, w, cl)
mn_eb(cols(X), B, Vs, eqs)
P = mn_P(X, B)
A = J(1, 4, .)
A = mean(P :* (J(rows(P), 1, 1) * B[1, .] :- rowsum(P :* B[1, .])), w)
printf("  weighted formula AMEs, x1: %13.10f %13.10f %13.10f %13.10f\n", A[1], A[2], A[3], A[4])
st_matrix("AMEW", A)
end
forvalues c = 1/4 {
    rpost e_formula_pw ame "`c'" AMEW[1,`c']
}
drop touse

* ============================================================ (f) estat ic
display as text _n "==== (f) estat ic"
foreach tag in unw pw {
    if "`tag'" == "unw" quietly mlogit y4 x1 x2 i.f1
    else quietly mlogit y4 x1 x2 i.f1 [pweight = w], vce(robust)
    capture noisily estat ic
    rpost f_`tag' rc "" _rc
    if _rc == 0 {
        matrix S = r(S)
        local cn : colnames S
        forvalues c = 1/`=colsof(S)' {
            local a : word `c' of `cn'
            rpost f_`tag' `a' "" S[1,`c']
        }
    }
}

* ============================================================== (g) tests
display as text _n "==== (g) the two tests"
* A predictor's coefficients across every equation: Wald (test) and LR
* (lrtest against the model without it), and SPost13's mlogtest, lr wald
foreach vce in oim robust cluster pw_robust pw_cluster {
    local wexp ""
    local opt ""
    if "`vce'" == "robust" local opt "vce(robust)"
    if "`vce'" == "cluster" local opt "vce(cluster cluster_id)"
    if "`vce'" == "pw_robust" {
        local wexp "[pweight = w]"
        local opt "vce(robust)"
    }
    if "`vce'" == "pw_cluster" {
        local wexp "[pweight = w]"
        local opt "vce(cluster cluster_id)"
    }
    quietly mlogit y4 x1 x2 i.f1 `wexp', `opt'
    estimates store full
    test x1
    post_test g_`vce'_wald_x1
    test 2.f1 3.f1
    post_test g_`vce'_wald_f1
    * Combining two outcomes: Bus and Train (both non-base), and Car (the
    * base) and Bus. Every coefficient but the intercept equal
    test ([Bus]x1 = [Train]x1) ([Bus]x2 = [Train]x2) ([Bus]2.f1 = [Train]2.f1) ([Bus]3.f1 = [Train]3.f1)
    post_test g_`vce'_wald_comb23
    test [Bus]: x1 x2 2.f1 3.f1
    post_test g_`vce'_wald_comb12
    * Stata's own equation-equality test also equates the intercepts
    test [Bus = Train]
    post_test g_`vce'_wald_eqeq23
    * LR: against the model without x1, without f1, and with the constraints
    quietly mlogit y4 x2 i.f1 `wexp', `opt'
    estimates store nox1
    capture noisily lrtest full nox1
    rpost g_`vce'_lr_x1 rc "" _rc
    if _rc == 0 post_test g_`vce'_lr_x1
    quietly mlogit y4 x1 x2 `wexp', `opt'
    estimates store nof1
    capture noisily lrtest full nof1
    rpost g_`vce'_lr_f1 rc "" _rc
    if _rc == 0 post_test g_`vce'_lr_f1
    constraint drop _all
    constraint 1 [Bus]x1 = [Train]x1
    constraint 2 [Bus]x2 = [Train]x2
    constraint 3 [Bus]2.f1 = [Train]2.f1
    constraint 4 [Bus]3.f1 = [Train]3.f1
    quietly mlogit y4 x1 x2 i.f1 `wexp', `opt' constraints(1/4)
    estimates store comb23
    capture noisily lrtest full comb23
    rpost g_`vce'_lr_comb23 rc "" _rc
    if _rc == 0 post_test g_`vce'_lr_comb23
    constraint 5 [Bus]x1 = 0
    constraint 6 [Bus]x2 = 0
    constraint 7 [Bus]2.f1 = 0
    constraint 8 [Bus]3.f1 = 0
    quietly mlogit y4 x1 x2 i.f1 `wexp', `opt' constraints(5/8)
    estimates store comb12
    capture noisily lrtest full comb12
    rpost g_`vce'_lr_comb12 rc "" _rc
    if _rc == 0 post_test g_`vce'_lr_comb12
    * SPost13
    quietly estimates restore full
    capture noisily mlogtest, wald lr
    rpost g_`vce'_mlogtest_wald_lr rc "" _rc
    if _rc == 0 post_rmats g_`vce'_mlogtest_wald_lr
    quietly estimates restore full
    capture noisily mlogtest, combine
    rpost g_`vce'_mlogtest_combine rc "" _rc
    if _rc == 0 post_rmats g_`vce'_mlogtest_combine
    quietly estimates restore full
    capture noisily mlogtest, lrcomb
    rpost g_`vce'_mlogtest_lrcomb rc "" _rc
    if _rc == 0 post_rmats g_`vce'_mlogtest_lrcomb
    estimates drop full nox1 nof1 comb23 comb12
}
* The LR test of combining two outcomes, as SPost13 computes it, needs the
* constrained fit's log likelihood; the closed form check: LR = 2(ll - ll_c)
* IIA (documentation only)
quietly mlogit y4 x1 x2 i.f1
set seed 35261029
capture noisily mlogtest, iia
rpost g_iia rc "" _rc
if _rc == 0 post_rmats g_iia

* ===================================================== (h) edge behavior
display as text _n "==== (h) perfect prediction and nonexistence"
capture frame drop F_edge
frame create F_edge str24 case str10 model str8 se_type str8 tol str6 block str60 term str40 col str24 quantity double value str244 strvalue

capture program drop setc
program define setc
    args case model se tol
    global C_case "`case'"
    global C_model "`model'"
    global C_se "`se'"
    global C_tol "`tol'"
end

capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_model") ("$C_se") ("$C_tol") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

capture program drop post_table
program define post_table
    args block T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            prow `block' "`tj'" "" `q' `T'[`i',`j']
        }
    }
end

* As script 21's emsgs
capture program drop emsgs
program define emsgs
    args file rc
    local k = 0
    local nc = 0
    local bu = 0
    local last ""
    tempname fh
    file open `fh' using "`file'", read text
    file read `fh' line
    local eof = r(eof)
    while `eof' == 0 {
        local t `"`macval(line)'"'
        file read `fh' line
        local eof = r(eof)
        while `eof' == 0 & substr(`"`macval(line)'"', 1, 2) == "> " {
            local more = substr(`"`macval(line)'"', 3, .)
            local t `"`macval(t)'`macval(more)'"'
            file read `fh' line
            local eof = r(eof)
        }
        local t = strtrim(subinstr(`"`macval(t)'"', `"""', "'", .))
        if `"`macval(t)'"' != "" local last `"`macval(t)'"'
        if strpos(`"`macval(t)'"', "(not concave)") local ++nc
        else if strpos(`"`macval(t)'"', "(backed up)") local ++bu
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|completely determined|predict|not allowed|categories|does not vary|too few|omitted|cannot be computed|too many|r\([0-9]+\);)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            prow msg "" "" line`k' . `"`macval(t)'"'
        }
    }
    file close `fh'
    prow msg "" "" n_not_concave `nc'
    prow msg "" "" n_backed_up `bu'
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        prow msg "" "" last_line . `"`macval(last)'"'
    }
end

capture program drop rclear
program define rclear, rclass
    return clear
end

* As script 21's efit, for mlogit and mprobit: the return code, the messages,
* and, when the return code is 0 or the command still posted e(b), r(table),
* the e() results, the omitted terms, the rank of e(V), e(out), and the
* largest |b| and SE among the coefficients that are not omitted
capture program drop efit
program define efit
    display as text _n "==== $C_case ($C_model, $C_se, $C_tol): `0'"
    tempfile msgfile
    tempname T B
    ereturn clear
    rclear
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `T' = r(table)
    quietly log close msgs
    prow fit "" "" rc `rc'
    emsgs "`msgfile'.log" `rc'
    erase "`msgfile'.log"
    local posted = 0
    if `rc' != 0 {
        display as text "  return code `rc'"
        capture confirm matrix e(b)
        local nob = _rc
        capture confirm matrix e(V)
        if `nob' | _rc | "`e(cmd)'" == "" exit
        local posted = 1
        prow fit "" "" posted_after_error 1
        display as text "  e(b) was posted: recorded"
    }
    if missing(rownumb(`T', "b")) {
        assert `posted'
        quietly ereturn display
        matrix `T' = r(table)
    }
    assert !missing(rownumb(`T', "b"))
    matrix `B' = e(b)
    post_table coef `T'
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank k_out converged ic baseout {
        prow fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce {
        prow fit "" "" `s' . "`e(`s')'"
    }
    local names : colfullnames `B'
    local omitted ""
    foreach t of local names {
        if ustrregexm("`t'", "(^|:)[0-9]*o\.") local omitted "`omitted' `t'"
    }
    local omitted = strtrim("`omitted'")
    prow fit "" "" omitted . "`omitted'"
    mata: st_numscalar("E_RANK_V", rank(st_matrix("e(V)")))
    prow fit "" "" rank_V scalar(E_RANK_V)
    tempname C
    capture matrix `C' = e(out)
    if _rc == 0 {
        forvalues j = 1/`=colsof(`C')' {
            prow fit "`j'" "" out `C'[1,`j']
        }
    }
    _ms_omit_info `B'
    tempname OM
    matrix `OM' = r(omit)
    mata: OM = st_matrix("`OM'"); TT = st_matrix("`T'"); keep = selectindex(!OM); ///
        st_numscalar("E_MAXB", max(abs(TT[1, keep]))); st_numscalar("E_MAXSE", max(TT[2, keep]))
    prow fit "" "" max_abs_b scalar(E_MAXB)
    prow fit "" "" max_se scalar(E_MAXSE)
    display as text "  N = " e(N) ", k_out = " e(k_out) ", converged = " e(converged) ", iterations = " e(ic) ", rank of e(V) = " ///
        scalar(E_RANK_V) " of " colsof(`B') "; max |b| = " %10.4g scalar(E_MAXB) ", max se = " %10.4g scalar(E_MAXSE) "; omitted:`omitted'"
end

* The edge variables. Every one is a function of the data, the row order and
* the uniforms drawn here (seed 35261028), saved with the data
set seed 35261028
generate double u_e = runiform()
generate long c4 = sum(y4 == 4)
generate long cn4 = sum(y4 != 4)
generate long c2 = sum(y4 == 2)
generate long cne4 = sum(y4 != 4)
generate long cne1 = sum(y4 != 1)
forvalues j = 1/4 {
    generate long cy`j' = sum(y4 == `j')
}
* Covariates
*   x_rest   separates Walk from every other outcome (complete)
*   x_restq  the same with 10 rows of each side tied at 1 (quasi-complete)
*   x_block  separates {Car, Bus} from {Train, Walk}
*   x_pb     separates Bus from Car (the base) only; Train and Walk overlap both
*   x_pn     separates Bus from Train only; Car and Walk overlap both
generate double x_rest = cond(y4 == 4, 1 + u_e, u_e)
generate double x_restq = x_rest
replace x_restq = 1 if (y4 == 4 & c4 <= 10) | (y4 != 4 & cn4 <= 10)
generate double x_block = cond(y4 <= 2, u_e, 1 + u_e)
generate double x_pb = cond(y4 == 1, u_e, cond(y4 == 2, 1 + u_e, 2 * u_e))
generate double x_pn = cond(y4 == 2, u_e, cond(y4 == 3, 1 + u_e, 2 * u_e))
* Factor levels (code 4 added to f1)
*   f_one     level 4 = the first 40 Bus rows: all of its rows are Bus
*   f_never   level 4 = the first 120 rows that are not Walk: never Walk
*   f_nobase  level 4 = the first 120 rows that are not Car: never the base
*   f_refnw   the reference level (Low income) never Walk: its Walk rows
*             moved to Middle income
*   f_rare    level 4 = the first 30 rows of Car, Bus and Train and the first
*             Walk row: every outcome present, Walk once (identified)
*   f_single  level 4 = row 1 only
generate byte f_one = cond(y4 == 2 & c2 <= 40, 4, f1)
generate byte f_never = cond(y4 != 4 & cne4 <= 120, 4, f1)
generate byte f_nobase = cond(y4 != 1 & cne1 <= 120, 4, f1)
generate byte f_refnw = cond(f1 == 1 & y4 == 4, 2, f1)
generate byte f_rare = cond((y4 <= 3 & cy1 <= 30 & y4 == 1) | (y4 == 2 & cy2 <= 30) | (y4 == 3 & cy3 <= 30) | (y4 == 4 & cy4 <= 1), 4, f1)
generate byte f_single = cond(_n == 1, 4, f1)
foreach v in f_one f_never f_nobase f_refnw f_rare f_single {
    tabulate `v' y4
}
* Outcomes
*   y_comb   Walk exactly when x1 + x2 > its 80th percentile; the former Walk
*            rows below it become Car, Bus or Train by row number
*   y_cpair  among Car and Bus rows, Bus exactly when x1 + x2 > 0: Bus
*            separated from the base by x1 + x2; Train and Walk unchanged
*   y_empty  y4 on the rows with y4 != 3 (Train empty)
*   y2       two categories; y_const one
generate double s12 = x1 + x2
_pctile s12, p(80)
local q80 = r(r1)
generate byte y_comb = cond(s12 > `q80', 4, cond(y4 == 4, 1 + mod(_n, 3), y4))
generate byte y_cpair = cond(y4 <= 2, cond(s12 > 0, 2, 1), y4)
label values y_comb y_cpair mode
tabulate y_comb
tabulate y_cpair
generate byte y2 = 1 + (y4 >= 3)
generate byte y_const = 1
save "`outdir'/28_sim_multinomial.dta", replace

* The fits
foreach tol in default tight {
    local T ""
    if "`tol'" == "tight" local T "`TOL'"
    foreach v in x_rest x_restq x_block x_pb x_pn {
        setc `v' mlogit oim `tol'
        efit mlogit y4 x1 x2 i.f1 `v', `T'
    }
    foreach v in f_one f_never f_nobase f_refnw f_rare f_single {
        setc `v' mlogit oim `tol'
        efit mlogit y4 x1 x2 i.`v', `T'
    }
    setc comb mlogit oim `tol'
    efit mlogit y_comb x1 x2 i.f1, `T'
    setc cpair mlogit oim `tol'
    efit mlogit y_cpair x1 x2 i.f1, `T'
}
* The fits without the level's rows (what the binary rule would give)
setc f_one_drop mlogit oim tight
efit mlogit y4 x1 x2 i.f_one if f_one != 4, `TOL'
setc f_single_drop mlogit oim tight
efit mlogit y4 x1 x2 i.f_single if f_single != 4, `TOL'
* The outcome
setc empty mlogit oim default
efit mlogit y4 x1 x2 i.f1 if y4 != 3
setc two_cat mlogit oim default
efit mlogit y2 x1 x2 i.f1
generate byte y2b = y2 == 2
quietly logit y2b x1 x2 i.f1
drop y2b
display as text "  logit of y2: x1 " %21.15g _b[x1] ", ll " %21.15g e(ll)
setc const mlogit oim default
efit mlogit y_const x1 x2 i.f1
* Negative controls for the combination rule: one row whose own-category
* probability is numerically 1 (row 1 duplicated with x1 = 200 and Walk), and
* the same with x1 multiplied by 1e5
preserve
expand 2 in 1, generate(dup)
replace x1 = 200 if dup
replace y4 = 4 if dup
setc nc1 mlogit oim tight
efit mlogit y4 x1 x2 i.f1, `TOL'
quietly predict double pnc, outcome(4)
quietly summarize pnc if dup
display as text "  nc1: P(Walk) of the added row = " %21.17g r(mean) ", ln(1 - P) = " ln1m(r(mean))
generate double x1e5 = x1 * 1e5
setc nc2 mlogit oim tight
efit mlogit y4 x1e5 x2 i.f1, `TOL'
restore
* The same cases under mprobit (default integration points)
foreach v in x_rest x_pb x_pn {
    setc `v' mprobit oim default
    efit mprobit y4 x1 x2 i.f1 `v'
}
foreach v in f_one f_never f_rare {
    setc `v' mprobit oim default
    efit mprobit y4 x1 x2 i.`v'
}
setc comb mprobit oim default
efit mprobit y_comb x1 x2 i.f1
setc cpair mprobit oim default
efit mprobit y_cpair x1 x2 i.f1
setc two_cat mprobit oim default
efit mprobit y2 x1 x2 i.f1
setc const mprobit oim default
efit mprobit y_const x1 x2 i.f1

frame F_edge: save "`outdir'/28_stata_multinomial_edge.dta", replace

* ========================================================= (i) convergence
display as text _n "==== (i) convergence: default tolerances against 1e-14"
foreach vce in oim robust cluster pw_robust pw_cluster {
    local wexp ""
    local opt ""
    if "`vce'" == "robust" local opt "vce(robust)"
    if "`vce'" == "cluster" local opt "vce(cluster cluster_id)"
    if "`vce'" == "pw_robust" {
        local wexp "[pweight = w]"
        local opt "vce(robust)"
    }
    if "`vce'" == "pw_cluster" {
        local wexp "[pweight = w]"
        local opt "vce(cluster cluster_id)"
    }
    quietly mlogit y4 x1 x2 i.f1 `wexp', `opt'
    matrix b0 = e(b)
    matrix V0 = e(V)
    local ic0 = e(ic)
    scalar ll0 = e(ll)
    quietly mlogit y4 x1 x2 i.f1 `wexp', `opt' `TOL'
    display as text "  `vce': mreldif b " %9.3e mreldif(b0, e(b)) ", V " %9.3e mreldif(V0, e(V)) ", ll " %9.3e reldif(ll0, e(ll)) ///
        "; iterations " `ic0' " and " e(ic) ", converged " e(converged)
    rpost i_`vce' b_mreldif "" mreldif(b0,e(b))
    rpost i_`vce' V_mreldif "" mreldif(V0,e(V))
    rpost i_`vce' ll_reldif "" reldif(ll0,e(ll))
    rpost i_`vce' ic_default "" `ic0'
    rpost i_`vce' ic_tight "" e(ic)
}
* The score sum at the default and tight estimates (unweighted OIM)
quietly mlogit y4 x1 x2 d2 d3
capture drop touse
generate byte touse = e(sample)
mata: X = .; yp = .; w = .; cl = .; B = .; Vs = .; eqs = .; mn_data("y4", "x1 x2 d2 d3", "", "", X, yp, w, cl); mn_eb(cols(X), B, Vs, eqs); ///
    printf("  default: max |score sum| %9.3e\n", max(abs(colsum(mn_S(X, B, yp, w, eqs)))))
quietly mlogit y4 x1 x2 d2 d3, `TOL'
mata: mn_eb(cols(X), B, Vs, eqs); printf("  tight: max |score sum| %9.3e\n", max(abs(colsum(mn_S(X, B, yp, w, eqs)))))
drop touse

* ================================================================ (j) mprobit
display as text _n "==== (j) mprobit"
lablines j_default mprobit y4 x1 x2 i.f1
post_fit j_default
ereturn list
matrix bmp = e(b)
local mp_base = e(baseout)
display as text "  default base: " e(baseout) " (mlogit's: 1); e(ml_method) = `e(ml_method)', e(technique) = `e(technique)', e(user) = `e(user)'"
* Sign against mlogit: the same signs for the slopes?
quietly mlogit y4 x1 x2 i.f1
matrix bml = e(b)
mata: bp = st_matrix("bmp"); bl = st_matrix("bml"); k = selectindex(bl :!= 0 :& bp :!= 0); ///
    printf("  slopes and intercepts with the same sign in mprobit and mlogit: %g of %g; ratio mlogit/mprobit, median %8.4f\n", ///
    sum(sign(bp[k]) :== sign(bl[k])), cols(k), sort((bl[k] :/ bp[k])', 1)[ceil(cols(k) / 2)])
* probitparam
quietly mprobit y4 x1 x2 i.f1, `TOL'
matrix bt = e(b)
scalar llt = e(ll)
matrix Vt = e(V)
lablines j_probitparam mprobit y4 x1 x2 i.f1, probitparam `TOL'
post_fit j_probitparam
mata: b1 = st_matrix("bt"); b2 = st_matrix("e(b)"); k = selectindex(b1 :!= 0); ///
    r = b2[k] :/ b1[k]; printf("  probitparam / default: coefficient ratios from %15.12f to %15.12f (1/sqrt(2) = %15.12f)\n", min(r), max(r), 1 / sqrt(2)); ///
    V1 = st_matrix("Vt"); V2 = st_matrix("e(V)"); printf("  probitparam V against the default V / 2: mreldif %9.3e\n", mreldif(V2, V1 / 2))
display as text "  ll: probitparam " %21.15g e(ll) ", default " %21.15g llt "; reldif " %9.3e reldif(e(ll), llt)
* baseoutcome()
quietly mprobit y4 x1 x2 i.f1, baseoutcome(3)
display as text "  baseoutcome(3): e(baseout) = " e(baseout) ", ll " %21.15g e(ll)
* vce and weights
capture noisily mprobit y4 x1 x2 i.f1 [pweight = w], vce(oim)
rpost j_pw_oim rc "" _rc
foreach vce in robust cluster pw_robust pw_cluster {
    local wexp ""
    local opt "vce(robust)"
    if "`vce'" == "cluster" | "`vce'" == "pw_cluster" local opt "vce(cluster cluster_id)"
    if substr("`vce'", 1, 2) == "pw" local wexp "[pweight = w]"
    lablines j_`vce' mprobit y4 x1 x2 i.f1 `wexp', `opt'
    post_fit j_`vce'
}
* margins after mprobit
quietly mprobit y4 x1 x2 i.f1
margins, dydx(*)
post_margins j_ame
matrix SUM = J(1, 4, 0)
forvalues j = 1/4 {
    quietly margins, dydx(*) predict(outcome(`j'))
    matrix MJ = r(b)
    matrix SUM = SUM + (MJ[1, "x1"], MJ[1, "x2"], MJ[1, "2.f1"], MJ[1, "3.f1"])
}
display as text "  mprobit AME sums across outcomes:"
matrix list SUM, format(%10.3e)
* Precision: default against tight tolerances; the score sum at each
quietly mprobit y4 x1 x2 i.f1
matrix b0 = e(b)
matrix V0 = e(V)
local ic0 = e(ic)
quietly mprobit y4 x1 x2 i.f1, `TOL'
local rct = _rc
display as text "  mprobit default against tight: mreldif b " %9.3e mreldif(b0, e(b)) ", V " %9.3e mreldif(V0, e(V)) "; iterations `ic0' and " e(ic) ", converged " e(converged)
rpost j_conv b_mreldif "" mreldif(b0,e(b))
rpost j_conv V_mreldif "" mreldif(V0,e(V))
* The gradient Stata reports at each fit
quietly mprobit y4 x1 x2 i.f1
matrix g0 = e(gradient)
quietly mprobit y4 x1 x2 i.f1, `TOL'
matrix g1 = e(gradient)
mata: printf("  max |e(gradient)|: default %9.3e, tight %9.3e\n", max(abs(st_matrix("g0"))), max(abs(st_matrix("g1"))))

* =================================================== (k), (l) intpoints
display as text _n "==== (k) intpoints, (l) time per fit"
foreach p in 15 30 60 100 150 200 300 500 1000 {
    timer clear 1
    timer on 1
    capture quietly mprobit y4 x1 x2 i.f1, intpoints(`p')
    local rc = _rc
    timer off 1
    quietly timer list 1
    local t_def = r(t1)
    rpost k_p`p' rc_default "" `rc'
    if `rc' {
        display as text "  intpoints(`p'): rc = `rc'"
        capture noisily mprobit y4 x1 x2 i.f1, intpoints(`p')
        continue
    }
    local ic_def = e(ic)
    timer clear 2
    timer on 2
    capture quietly mprobit y4 x1 x2 i.f1, intpoints(`p') `TOL'
    local rc = _rc
    timer off 2
    quietly timer list 2
    rpost k_p`p' rc_tight "" `rc'
    rpost k_p`p' seconds_default "" `t_def'
    rpost k_p`p' seconds_tight "" r(t2)
    rpost k_p`p' ic_default "" `ic_def'
    rpost k_p`p' ic_tight "" e(ic)
    rpost k_p`p' ll "" e(ll)
    rpost k_p`p' converged "" e(converged)
    display as text "  intpoints(`p'): default fit " %6.2f `t_def' " s (" `ic_def' " iterations); tight fit " %6.2f r(t2) " s (" e(ic) ///
        " iterations, rc `rc', converged " e(converged) "); ll " %21.15g e(ll)
    matrix T = r(table)
    local names : colfullnames T
    forvalues j = 1/`=colsof(T)' {
        local tj : word `j' of `names'
        rpost k_p`p' b "`tj'" T[1,`j']
        rpost k_p`p' se "`tj'" T[2,`j']
    }
    matrix bp`p' = e(b)
    matrix sp`p' = vecdiag(e(V))
    scalar llp`p' = e(ll)
}
* Changes between point counts, relative to the highest that ran
local plist ""
foreach p in 15 30 60 100 150 200 300 500 1000 {
    capture confirm matrix bp`p'
    if _rc == 0 local plist "`plist' `p'"
}
local ptop : word `: word count `plist'' of `plist'
display as text "  point counts that ran:`plist'; reference `ptop'"
foreach p of local plist {
    mata: b1 = st_matrix("bp`p'"); b2 = st_matrix("bp`ptop'"); s1 = sqrt(st_matrix("sp`p'")); s2 = sqrt(st_matrix("sp`ptop'")); ///
        k = selectindex(b2 :!= 0); ///
        printf("  %4.0f points: mreldif b %9.3e, se %9.3e, ll %9.3e\n", `p', mreldif(b1[k], b2[k]), mreldif(s1[k], s2[k]), reldif(st_numscalar("llp`p'"), st_numscalar("llp`ptop'"))); ///
        st_numscalar("K_B", mreldif(b1[k], b2[k])); st_numscalar("K_S", mreldif(s1[k], s2[k]))
    rpost k_p`p' b_mreldif_top "" scalar(K_B)
    rpost k_p`p' se_mreldif_top "" scalar(K_S)
    rpost k_p`p' ll_reldif_top "" reldif(llp`p',llp`ptop')
}

frame mres: save "`outdir'/28_stata_multinomial_results.dta", replace
log close mn
