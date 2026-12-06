* 19_stata_ordered_behavior.do
*
* Exploratory, for version 0.4 (ordered outcomes, Phase O0): how Stata's
* -ologit- and -oprobit- parameterize the model and treat the outcome's
* values, their robust and clustered multipliers, inference and model
* tests, probability weights, margins, odds ratios and information
* criteria, perfect prediction, and convergence; and how the user-written
* -brant- (SPost13) and -gologit2- behave. Nothing it writes is a reference
* file.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\19_stata_ordered_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: SPost13 (-brant-), -oparallel- and -gologit2- come from
* the ado folder (RAIDERMETRICS_STATA_ADO, by default
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado;
* validation/stata_ado_lib.do), which is put
* first on the ado-path for this run (adopath ++), because the owner's
* PLUS also holds SPost13 and an older gologit2 (3.2.5), which would
* otherwise be found first. All three are installed there by the setup in
* ORDINAL_SPEC.md ("Installing the commands on a new machine"), never by a
* do-file. The log records -which- for each command, with its version line
* and path. The do-file stops unless all three are read from the ado
* folder, and unless brant.ado's, oparallel.ado's and gologit2.ado's
* SHA-256 are the values ORDINAL_SPEC records (computed with Windows'
* certutil).
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  validation/output/19_stata_ordered_behavior.log
*         validation/output/19_sim_ordered.dta            the data with y5
*         validation/output/19_stata_ordered_results.dta  long form: case,
*                                                         quantity, term, value
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* The outcome y5 has five categories, cut from y at its 10th, 30th, 65th and
* 90th percentiles, so the shares are 10/20/35/25/10 percent. Models: y5 on
* x1, x2 and f1, with f1 entered as the dummies d2 and d3 (for the Mata
* checks, -brant- and -gologit2-) or as i.f1 (for margins).
*
* Parts
*   a  parameterization, signs and the outcome's values
*   b  robust and clustered multipliers (Mata)
*   c  z or t inference; LR or Wald model test, and its df
*   d  probability weights with each vce() option
*   e  margins, dydx(*): every outcome, sums across outcomes, discrete
*      changes, atmeans, margins f1; with weights and clustering
*   f  ologit, or; estat ic
*   g  perfect prediction, a two-category outcome, an outcome that does not
*      vary
*   h  convergence: default tolerances against 1e-14
*   i  the Brant test: SPost13's brant, detail, with oparallel as a
*      cross-check of the overall statistic; brant after probability
*      weights, clustering and oprobit
*   j  gologit2, at the default and at tight tolerances

version 19
clear all
set more off

local outdir : env RAIDERMETRICS_REF_DIR
if "`outdir'" == "" local outdir "validation/output"
local outdir = subinstr("`outdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/19_stata_ordered_behavior.log", replace text name(ord)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

* ---------------------------------------------------------------- packages
* The ado folder goes first on the ado-path, ahead of the owner's PLUS
* (which also holds SPost13, and an older gologit2). Nothing is installed
* here: the setup puts all three commands in the ado folder, and the
* do-file stops unless oparallel and gologit2 are the recorded versions.
include "validation/stata_ado_lib.do"
rm_check_ado oparallel "`sha_oparallel'" "`adodir'"
rm_check_ado gologit2 "`sha_gologit2'" "`adodir'"
which brant
which oparallel
which gologit2
foreach cmd in brant oparallel gologit2 {
    quietly findfile `cmd'.ado
    display as text "  `cmd' is read from `r(fn)'"
    if "`cmd'" != "brant" assert strpos(subinstr("`r(fn)'", "\", "/", .), "`adodir'") == 1
}
* SPost13's brant comes from the tools folder, at the version ORDINAL_SPEC.md
* records ("The user-written commands"): the do-file stops unless brant.ado is
* read from there and its SHA-256, computed with Windows' certutil, is the
* recorded value.
local brant_sha256 "85c707ca157e57cb95429c0df4b84945805884327c4de6e5250b9c492b37733f"
quietly findfile brant.ado
local brant_fn = subinstr("`r(fn)'", "\", "/", .)
if strpos("`brant_fn'", "`adodir'") != 1 {
    display as error "brant is read from `brant_fn', not from `adodir'."
    display as error "Install SPost13 there as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
    exit 601
}
tempfile brant_hash
tempname brant_fh
shell certutil -hashfile "`brant_fn'" SHA256 > "`brant_hash'"
local brant_got ""
capture file open `brant_fh' using "`brant_hash'", read text
if _rc == 0 {
    file read `brant_fh' brant_line
    file read `brant_fh' brant_line
    file close `brant_fh'
    local brant_got = lower(subinstr(strtrim(`"`brant_line'"'), " ", "", .))
}
if "`brant_got'" != "`brant_sha256'" {
    display as error "brant.ado (`brant_fn') has SHA-256 `brant_got', not the recorded `brant_sha256'."
    display as error "Install SPost13 4.0.0 into `adodir' as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
    exit 9
}
display as text "  brant.ado's SHA-256 is the recorded value"

* ------------------------------------------------------------------ results
capture frame drop ores
frame create ores str40 case str16 quantity str64 term double value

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
        if `i' < . {
            forvalues j = 1/`k' {
                local tj : word `j' of `terms'
                frame post ores ("`case'") ("`q'") ("`tj'") (`T'[`i', `j'])
            }
        }
    }
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p k_cat rank ic converged {
        capture frame post ores ("`case'") ("`s'") ("") (e(`s'))
    }
    display as text "`case': e(cmd) = `e(cmd)', e(vce) = `e(vce)', e(vcetype) = `e(vcetype)', e(chi2type) = `e(chi2type)', e(wtype) = `e(wtype)'"
    display as text "  test statistic row of r(table): `stat'; df row: " el(`T', rownumb(`T', "df"), 1) "; e(df_r) = " e(df_r)
    display as text "  N = " e(N) ", N_clust = " e(N_clust) ", k_cat = " e(k_cat) ", ll = " %21.0g e(ll) ", ll_0 = " %21.0g e(ll_0)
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
            frame post ores ("`case'") ("`q'") ("`tj'") (`T'[`i', `j'])
        }
    }
    display as text "`case': r(N) = " r(N) ", columns = `k', test statistic row: `stat'"
    display as text "  columns: `terms'"
end

* ------------------------------------------------------------------- Mata
* theta = (beta \ cuts) as in e(b) of -ologit y5 x1 x2 d2 d3-, and the model
* P(y <= j) = F(cut_j - x'beta), F the logistic or normal cdf. The scores
* are analytic; the observed Hessian is the central difference of the score
* sum (accurate to about 1e-10 relative), which is enough to tell the
* candidate multipliers apart (n/(n - 1) - 1 = 5e-4 here).
mata:
mata set matastrict off

real colvector ord_cdf(real colvector z, string scalar link) {
    if (link == "logit") return(invlogit(z))
    return(normal(z))
}

real colvector ord_pdf(real colvector z, string scalar link) {
    real colvector F
    if (link == "logit") {
        F = invlogit(z)
        return(F :* (1 :- F))
    }
    return(normalden(z))
}

// The bounds of each row's category: lower cut and upper cut minus x'beta
void ord_z(real colvector th, real colvector y, real matrix X, zl, zu) {
    real scalar k, J
    real colvector cl, xb
    k = cols(X)
    J = rows(th) - k + 1
    cl = (-1e300 \ th[(k + 1)..rows(th)] \ 1e300)
    xb = X * th[1..k]
    zl = cl[y] :- xb
    zu = cl[y :+ 1] :- xb
}

real scalar ord_ll(real colvector th, real colvector y, real matrix X, real colvector w, string scalar link) {
    ord_z(th, y, X, zl, zu)
    return(sum(w :* log(ord_cdf(zu, link) - ord_cdf(zl, link))))
}

real matrix ord_S(real colvector th, real colvector y, real matrix X, real colvector w, string scalar link) {
    real scalar k, J, c
    real matrix S
    real colvector p, fu, fl
    ord_z(th, y, X, zl, zu)
    k = cols(X)
    J = rows(th) - k + 1
    p = ord_cdf(zu, link) - ord_cdf(zl, link)
    fu = ord_pdf(zu, link)
    fl = ord_pdf(zl, link)
    S = J(rows(X), rows(th), 0)
    S[., 1..k] = -X :* ((fu - fl) :/ p)
    for (c = 1; c <= J - 1; c++) S[., k + c] = (fu :* (y :== c) - fl :* (y :== c + 1)) :/ p
    return(S :* w)
}

real matrix ord_H(real colvector th, real colvector y, real matrix X, real colvector w, string scalar link) {
    real scalar i, h
    real matrix H
    real colvector e
    H = J(rows(th), rows(th), 0)
    for (i = 1; i <= rows(th); i++) {
        h = 1e-5 * max((1, abs(th[i])))
        e = J(rows(th), 1, 0)
        e[i] = h
        H[., i] = (colsum(ord_S(th + e, y, X, w, link)) - colsum(ord_S(th - e, y, X, w, link)))' / (2 * h)
    }
    return((H + H') / 2)
}

// (a), (b), (c): the log likelihood from the formula, the variance from
// candidate formulas, and the model test
void ord_check(string scalar link, string scalar se, real scalar weighted) {
    real scalar n, k, nb, G, j, wald
    real colvector y, w, th, s
    real matrix X, eV, S, H, Vo, M, V1, Sc
    y = st_data(., "y5", "touse")
    X = st_data(., ("x1", "x2", "d2", "d3"), "touse")
    n = rows(X)
    nb = cols(X)
    w = weighted ? st_data(., "w", "touse") : J(n, 1, 1)
    th = st_matrix("e(b)")'
    eV = st_matrix("e(V)")
    k = rows(th)
    printf("{txt}ord_check(%s, %s, weighted = %g): n = %g, parameters = %g\n", link, se, weighted, n, k)
    printf("  |ll(formula P(y<=j) = F(cut_j - xb)) - e(ll)| / |e(ll)| = %9.3e\n", abs(ord_ll(th, y, X, w, link) - st_numscalar("e(ll)")) / abs(st_numscalar("e(ll)")))
    S = ord_S(th, y, X, w, link)
    printf("  max |score sum| = %9.3e (first-order condition)\n", max(abs(colsum(S))))
    H = ord_H(th, y, X, w, link)
    Vo = invsym(-H)
    if (se == "oim") {
        printf("  mreldif(inv(observed information), e(V)) = %9.3e\n", mreldif(Vo, eV))
    }
    else if (se == "robust") {
        M = cross(S, S)
        V1 = Vo * M * Vo
        printf("  multiplier 1:       mreldif = %9.3e\n", mreldif(V1, eV))
        printf("  multiplier n/(n-1): mreldif = %9.3e\n", mreldif(n / (n - 1) * V1, eV))
        printf("  multiplier n/(n-k): mreldif = %9.3e\n", mreldif(n / (n - k) * V1, eV))
    }
    else {
        info = panelsetup(st_data(., "cluster_id", "touse"), 1)
        G = rows(info)
        Sc = J(G, k, .)
        for (j = 1; j <= G; j++) Sc[j, .] = colsum(panelsubmatrix(S, j, info))
        M = cross(Sc, Sc)
        V1 = Vo * M * Vo
        printf("  G = %g\n", G)
        printf("  multiplier 1:                   mreldif = %9.3e\n", mreldif(V1, eV))
        printf("  multiplier G/(G-1):             mreldif = %9.3e\n", mreldif(G / (G - 1) * V1, eV))
        printf("  multiplier G/(G-1) (n-1)/(n-k): mreldif = %9.3e\n", mreldif(G / (G - 1) * (n - 1) / (n - k) * V1, eV))
    }
    s = (1, 2, 3, 4)
    wald = th[s]' * invsym(eV[s, s]) * th[s]
    printf("  Wald chi2(4) of the slopes from e(V) = %21.0g; e(chi2) = %21.0g (%s, df %g)\n", wald, st_numscalar("e(chi2)"), st_global("e(chi2type)"), st_numscalar("e(df_m)"))
    printf("  LR = 2 (ll - ll_0) = %21.0g\n", 2 * (st_numscalar("e(ll)") - st_numscalar("e(ll_0)")))
}

// (e): AMEs of x1 and x2 on each P(y = j) by the formula
// dP_j/dx = -beta (f(cut_j - xb) - f(cut_{j-1} - xb)), weighted mean, against
// margins
void ame_check(string scalar link, real scalar weighted) {
    real scalar n, nb, J, j, v
    real colvector y, w, th, xb, cl
    real matrix X, A
    y = st_data(., "y5", "touse")
    X = st_data(., ("x1", "x2", "d2", "d3"), "touse")
    n = rows(X)
    nb = cols(X)
    w = weighted ? st_data(., "w", "touse") : J(n, 1, 1)
    th = st_matrix("e(b)")'
    J = rows(th) - nb + 1
    cl = (-1e300 \ th[(nb + 1)..rows(th)] \ 1e300)
    xb = X * th[1..nb]
    A = J(2, J, .)
    for (v = 1; v <= 2; v++) for (j = 1; j <= J; j++) {
        A[v, j] = sum(w :* (-th[v] :* (ord_pdf(cl[j + 1] :- xb, link) - ord_pdf(cl[j] :- xb, link)))) / sum(w)
    }
    printf("{txt}ame_check(%s, weighted = %g): AMEs on P(y = 1) ... P(y = %g)\n", link, weighted, J)
    for (v = 1; v <= 2; v++) {
        printf("  x%g:", v)
        for (j = 1; j <= J; j++) printf(" %14.10f", A[v, j])
        printf("\n")
    }
    printf("  row sums (should be 0): %9.3e %9.3e\n", sum(A[1, .]), sum(A[2, .]))
    st_matrix("ame_formula", A)
}

// Sums across outcomes of the margins results, by term
void sum_outcomes(string scalar tokens) {
    real rowvector b
    string matrix cs
    string rowvector t
    real scalar i, j, s
    b = st_matrix("r(b)")
    cs = st_matrixcolstripe("r(b)")
    t = tokens(tokens)
    for (i = 1; i <= cols(t); i++) {
        s = 0
        for (j = 1; j <= cols(b); j++) if (strpos(cs[j, 1] + ":" + cs[j, 2], t[i])) s = s + b[j]
        printf("{txt}  sum across outcomes of %s = %9.3e\n", t[i], s)
    }
}
end

* ---------------------------------------------------------------------- data
use "validation/data/sim_ols_pw.dta", clear
_pctile y, p(10 30 65 90)
generate byte y5 = 1 + (y > r(r1)) + (y > r(r2)) + (y > r(r3)) + (y > r(r4))
label define y5lab 1 "Strongly disagree" 2 "Disagree" 3 "Neutral" 4 "Agree" 5 "Strongly agree"
label values y5 y5lab
generate byte d2 = f1 == 2
generate byte d3 = f1 == 3
tabulate y5
tabulate y5 f1, column nofreq
save "`outdir'/19_sim_ordered.dta", replace

* ===================================================== (a) parameterization
display _newline as result "(a) Parameterization, signs and the outcome's values"
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    `cmd' y5 x1 x2 d2 d3
    post_fit `cmd'_oim
    matrix list e(b)
    matrix list e(cat)
    capture drop touse
    generate byte touse = e(sample)
    mata: ord_check("`link'", "oim", 0)
}
* Signs: a positive coefficient moves probability toward higher categories
quietly ologit y5 x1 x2 d2 d3
predict double p_lo p_mid2 p_mid3 p_mid4 p_hi, pr
quietly summarize p_hi
local phi0 = r(mean)
quietly replace x1 = x1 + 1
predict double q_hi, outcome(5) pr
quietly summarize q_hi
display as text "  _b[x1] = " %9.4f _b[x1] "; mean P(y = 5) " %9.6f `phi0' " -> " %9.6f r(mean) " when x1 rises by 1"
quietly replace x1 = x1 - 1
drop p_lo p_mid2 p_mid3 p_mid4 p_hi q_hi

* The outcome's values: non-integer, non-consecutive and negative codes
generate double y_half = y5 / 2 + 0.25
generate double y_gap = y5^2
generate double y_neg = y5 - 3
quietly ologit y5 x1 x2 d2 d3
matrix b_base = e(b)
foreach v in y_half y_gap y_neg {
    quietly ologit `v' x1 x2 d2 d3
    matrix b_v = e(b)
    display as text "  ologit `v': e(k_cat) = " e(k_cat) ", mreldif(e(b), e(b) of y5) = " %9.3e mreldif(b_v, b_base)
    matrix list e(cat)
}
* A string outcome
capture noisily {
    generate str3 y_str = string(y5)
    ologit y_str x1 x2
}
display as text "  string outcome: _rc = " _rc
capture drop y_str
* Many categories
egen int y60 = cut(y), group(60)
capture noisily ologit y60 x1 x2 d2 d3
display as text "  60 categories: _rc = " _rc ", e(k_cat) = " e(k_cat)
egen int y120 = cut(y), group(120)
capture noisily ologit y120 x1 x2 d2 d3
display as text "  120 categories: _rc = " _rc ", e(k_cat) = " e(k_cat)
drop y60 y120

* ======================================== (b) robust and clustered multipliers
* ======================================== (c) inference and the model test
display _newline as result "(b, c) Robust and clustered multipliers; inference and model tests"
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    `cmd' y5 x1 x2 d2 d3, vce(robust)
    post_fit `cmd'_robust
    capture drop touse
    generate byte touse = e(sample)
    mata: ord_check("`link'", "robust", 0)
    `cmd' y5 x1 x2 d2 d3, vce(cluster cluster_id)
    post_fit `cmd'_cluster
    capture drop touse
    generate byte touse = e(sample)
    sort cluster_id, stable
    mata: ord_check("`link'", "cluster", 0)
}
* The LR test of the slopes against the intercept-only (thresholds-only) fit
quietly ologit y5 x1 x2 d2 d3
estimates store full
quietly ologit y5 if e(sample)
estimates store null
lrtest full null
display as text "  lrtest: chi2(" r(df) ") = " %21.0g r(chi2)

* ================================================ (d) probability weights
display _newline as result "(d) Probability weights"
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    capture noisily `cmd' y5 x1 x2 d2 d3 [pweight = w], vce(oim)
    display as text "  `cmd' [pweight], vce(oim): _rc = " _rc
    `cmd' y5 x1 x2 d2 d3 [pweight = w]
    post_fit `cmd'_pw_robust
    capture drop touse
    generate byte touse = e(sample)
    mata: ord_check("`link'", "robust", 1)
    `cmd' y5 x1 x2 d2 d3 [pweight = w], vce(cluster cluster_id)
    post_fit `cmd'_pw_cluster
    capture drop touse
    generate byte touse = e(sample)
    sort cluster_id, stable
    mata: ord_check("`link'", "cluster", 1)
}

* ======================================================= (e) margins
display _newline as result "(e) margins"
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    foreach case in oim pw_cluster {
        if "`case'" == "oim" {
            quietly `cmd' y5 x1 x2 i.f1
            local wt ""
        }
        else {
            quietly `cmd' y5 x1 x2 i.f1 [pweight = w], vce(cluster cluster_id)
            local wt "w"
        }
        display _newline as text "`cmd', `case':"
        margins, dydx(*)
        post_margins `cmd'_`case'_ame
        mata: sum_outcomes("x1 x2 2.f1 3.f1")
        margins, dydx(*) predict(outcome(1))
        margins, dydx(*) atmeans
        post_margins `cmd'_`case'_mem
        matrix list r(at)
        margins f1
        post_margins `cmd'_`case'_pm
        * The formula, on the d2/d3 fit (the same model)
        if "`case'" == "oim" {
            quietly `cmd' y5 x1 x2 d2 d3
            capture drop touse
            generate byte touse = e(sample)
            mata: ame_check("`link'", 0)
        }
        else {
            quietly `cmd' y5 x1 x2 d2 d3 [pweight = w], vce(cluster cluster_id)
            capture drop touse
            generate byte touse = e(sample)
            mata: ame_check("`link'", 1)
        }
    }
}

* ================================================ (f) odds ratios, estat ic
display _newline as result "(f) ologit, or; estat ic"
quietly ologit y5 x1 x2 d2 d3
ologit, or
post_fit ologit_or
capture noisily estat ic
capture noisily matrix list r(S)
quietly ologit y5 x1 x2 d2 d3 [pweight = w]
ologit, or
capture noisily estat ic
display as text "  estat ic after [pweight]: _rc = " _rc
capture noisily matrix list r(S)

* ==================================================== (g) perfect prediction
display _newline as result "(g) Perfect prediction, two categories, no variation"
set seed 20261029
* An outcome category with no rows in the estimation sample
capture noisily ologit y5 x1 x2 d2 d3 if y5 != 3
display as text "  category 3 empty: _rc = " _rc ", e(k_cat) = " e(k_cat)
capture noisily matrix list e(cat)
* A factor level that predicts the lowest, and one that predicts the highest,
* category
generate byte f_low = f1
replace f_low = 4 if y5 == 1 & runiform() < 0.5
generate byte f_high = f1
replace f_high = 4 if y5 == 5 & runiform() < 0.5
foreach v in f_low f_high {
    capture noisily ologit y5 x1 x2 i.`v'
    display as text "  `v': _rc = " _rc ", N = " e(N) ", converged = " e(converged) ", iterations = " e(ic)
    capture noisily oprobit y5 x1 x2 i.`v'
    display as text "  `v' (oprobit): _rc = " _rc ", N = " e(N) ", converged = " e(converged) ", iterations = " e(ic)
}
* A covariate that predicts the lowest, and one that predicts the highest,
* category (completely: every row of the category lies beyond every other)
generate double x_low = x1
replace x_low = -10 - runiform() if y5 == 1
generate double x_high = x1
replace x_high = 10 + runiform() if y5 == 5
foreach v in x_low x_high {
    capture noisily ologit y5 `v' x2 d2 d3
    display as text "  `v': _rc = " _rc ", N = " e(N) ", converged = " e(converged) ", iterations = " e(ic)
    capture noisily oprobit y5 `v' x2 d2 d3
    display as text "  `v' (oprobit): _rc = " _rc ", N = " e(N) ", converged = " e(converged) ", iterations = " e(ic)
}
* Two categories: the same as logit, with cut1 = -_cons
generate byte y2 = 1 + (y5 >= 4)
ologit y2 x1 x2 d2 d3
matrix b_o2 = e(b)
generate byte y2_01 = y2 == 2
logit y2_01 x1 x2 d2 d3
display as text "  two categories: ologit _b[x1] = " %12.8f b_o2[1, 1] ", logit _b[x1] = " %12.8f _b[x1] "; ologit cut1 = " %12.8f b_o2[1, 5] ", logit _cons = " %12.8f _b[_cons]
* An outcome that does not vary
generate byte y_const = 1
capture noisily ologit y_const x1 x2
display as text "  outcome does not vary: _rc = " _rc

* ========================================================= (h) convergence
display _newline as result "(h) Convergence: default tolerances against 1e-14"
local tight "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
foreach cmd in ologit oprobit {
    foreach case in oim robust cluster pw_robust pw_cluster {
        local wt = cond(substr("`case'", 1, 3) == "pw_", "[pweight = w]", "")
        local v = subinstr("`case'", "pw_", "", .)
        local vce = cond("`v'" == "oim", "", cond("`v'" == "cluster", "vce(cluster cluster_id)", "vce(robust)"))
        quietly `cmd' y5 x1 x2 d2 d3 `wt', `vce'
        matrix bD = e(b)
        matrix VD = e(V)
        local llD = e(ll)
        local icD = e(ic)
        quietly `cmd' y5 x1 x2 d2 d3 `wt', `vce' `tight'
        matrix bT = e(b)
        matrix VT = e(V)
        local llT = e(ll)
        quietly post_fit `cmd'_`case'_tight
        display as text "  `cmd' `case': iterations " `icD' " (default) and " e(ic) " (tight); mreldif b = " %9.3e mreldif(bD, bT) ", V = " %9.3e mreldif(VD, VT) ", |ll diff|/|ll| = " %9.3e abs(`llD' - `llT') / abs(`llT')
    }
}

* ================================================================ (i) brant
display _newline as result "(i) The Brant test"

* Post brant's r(chi2), r(df), r(p) and the per-predictor matrix
* r(ivtests) (one row per predictor: chi2, p>chi2, df), under `case'
capture program drop post_brant
program define post_brant
    args case
    frame post ores ("`case'") ("chi2") ("_all") (r(chi2))
    frame post ores ("`case'") ("df") ("_all") (r(df))
    frame post ores ("`case'") ("p") ("_all") (r(p))
    capture confirm matrix r(ivtests)
    if _rc == 0 {
        tempname M
        matrix `M' = r(ivtests)
        local rn : rownames `M'
        local cn : colnames `M'
        forvalues i = 1/`=rowsof(`M')' {
            local ri : word `i' of `rn'
            forvalues j = 1/`=colsof(`M')' {
                local cj : word `j' of `cn'
                frame post ores ("`case'") ("`cj'") ("`ri'") (`M'[`i', `j'])
            }
        }
    }
end

* SPost13's brant, and brant, detail, after ologit
quietly ologit y5 x1 x2 d2 d3
capture noisily brant
display as text "  brant: _rc = " _rc
return list
capture noisily matrix list r(ivtests)
capture noisily brant, detail
local brant_rc = _rc
display as text "  brant, detail: _rc = `brant_rc'"
local brant_chi2 = r(chi2)
return list
capture noisily matrix list r(ivtests)
if `brant_rc' == 0 post_brant brant_detail

* oparallel, as a cross-check of the overall statistic only
quietly ologit y5 x1 x2 d2 d3
capture noisily oparallel
display as text "  oparallel: _rc = " _rc
display as text "  overall Brant chi2: brant " %21.0g `brant_chi2' ", oparallel " %21.0g r(chi2_b) ///
    "; reldif = " %9.3e reldif(`brant_chi2', r(chi2_b))
frame post ores ("oparallel") ("chi2_b") ("_all") (r(chi2_b))
capture noisily oparallel, ic
display as text "  oparallel, ic: _rc = " _rc

* brant with factor-variable notation, probability weights, clustering, and
* after oprobit. Any message is quoted in the log; where brant runs, its
* statistic is set beside the unweighted, unclustered one.
quietly ologit y5 x1 x2 i.f1
capture noisily brant, detail
display as text "  brant after i.f1: _rc = " _rc
if _rc == 0 display as text "    chi2 = " %21.0g r(chi2) " (against " %21.0g `brant_chi2' ")"
quietly ologit y5 x1 x2 d2 d3 [pweight = w]
capture noisily brant, detail
display as text "  brant after [pweight]: _rc = " _rc
if _rc == 0 {
    display as text "    chi2 = " %21.0g r(chi2) " (against " %21.0g `brant_chi2' " unweighted)"
    post_brant brant_pweight
}
quietly ologit y5 x1 x2 d2 d3, vce(cluster cluster_id)
capture noisily brant, detail
display as text "  brant after vce(cluster): _rc = " _rc
if _rc == 0 {
    display as text "    chi2 = " %21.0g r(chi2) " (against " %21.0g `brant_chi2' " unclustered); reldif = " ///
        %9.3e reldif(r(chi2), `brant_chi2')
    post_brant brant_cluster
}
quietly ologit y5 x1 x2 d2 d3, vce(robust)
capture noisily brant
display as text "  brant after vce(robust): _rc = " _rc
if _rc == 0 display as text "    chi2 = " %21.0g r(chi2) "; reldif to the model-based fit = " %9.3e reldif(r(chi2), `brant_chi2')
quietly oprobit y5 x1 x2 d2 d3
capture noisily brant
display as text "  brant after oprobit: _rc = " _rc
* oparallel after weights and clustering (as in O0)
quietly ologit y5 x1 x2 d2 d3 [pweight = w]
capture noisily oparallel
display as text "  oparallel after [pweight]: _rc = " _rc
quietly ologit y5 x1 x2 d2 d3, vce(cluster cluster_id)
capture noisily oparallel
display as text "  oparallel after vce(cluster): _rc = " _rc
if _rc == 0 display as text "    chi2_b = " %21.0g r(chi2_b)

* ============================================================== (j) gologit2
display _newline as result "(j) gologit2"
* Parameterization: the proportional fit against ologit
quietly ologit y5 x1 x2 d2 d3
matrix b_ol = e(b)
estimates store po
gologit2 y5 x1 x2 d2 d3, pl
post_fit gologit2_pl
matrix list e(b)
display as text "  pl: _b[x1] = " %12.8f [#1]_b[x1] " against ologit " %12.8f b_ol[1, 1] "; equation 1 _cons = " %12.8f [#1]_b[_cons] " against ologit cut1 = " %12.8f b_ol[1, 5]
foreach link in logit probit {
    gologit2 y5 x1 x2 d2 d3, npl(x2) link(`link')
    post_fit gologit2_npl_`link'
    gologit2 y5 x1 x2 d2 d3, link(`link')
    post_fit gologit2_full_`link'
    predict double gp1 gp2 gp3 gp4 gp5
    quietly count if gp1 < 0 | gp2 < 0 | gp3 < 0 | gp4 < 0 | gp5 < 0
    display as text "  full `link': rows with a negative predicted probability = " r(N)
    drop gp1-gp5
}
* Tight tolerances (as in part h): does gologit2 accept them, and how far is
* its default fit from the tight one?
local tight "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
foreach link in logit probit {
    foreach m in npl full {
        local spec = cond("`m'" == "npl", "npl(x2)", "")
        quietly gologit2 y5 x1 x2 d2 d3, `spec' link(`link')
        matrix bD = e(b)
        local llD = e(ll)
        capture noisily quietly gologit2 y5 x1 x2 d2 d3, `spec' link(`link') `tight'
        local rc = _rc
        display as text "  gologit2 `m' `link' with `tight': _rc = `rc'"
        if `rc' == 0 {
            quietly post_fit gologit2_`m'_`link'_tight
            display as text "    iterations " e(ic) ", converged " e(converged) "; mreldif b (default, tight) = " ///
                %9.3e mreldif(bD, e(b)) ", |ll diff|/|ll| = " %9.3e abs(`llD' - e(ll)) / abs(e(ll))
        }
    }
}

* Odds ratios, vce() and weights
gologit2 y5 x1 x2 d2 d3, npl(x2) or
capture noisily gologit2 y5 x1 x2 d2 d3, npl(x2) vce(robust)
display as text "  vce(robust): _rc = " _rc
capture noisily gologit2 y5 x1 x2 d2 d3, npl(x2) vce(cluster cluster_id)
display as text "  vce(cluster): _rc = " _rc
if _rc {
    capture noisily gologit2 y5 x1 x2 d2 d3, npl(x2) cluster(cluster_id)
    display as text "  cluster(): _rc = " _rc
}
capture noisily gologit2 y5 x1 x2 d2 d3 [pweight = w], npl(x2) vce(cluster cluster_id)
display as text "  [pweight], vce(cluster): _rc = " _rc
if _rc == 0 post_fit gologit2_npl_pw_cluster
* Margins after gologit2
quietly gologit2 y5 x1 x2 d2 d3, npl(x2)
capture noisily margins, dydx(*)
display as text "  margins, dydx(*): _rc = " _rc
capture noisily margins, dydx(*) predict(outcome(1))
display as text "  margins, dydx(*) predict(outcome(1)): _rc = " _rc
if _rc == 0 post_margins gologit2_npl_ame1
* The likelihood-ratio test of the constraints
estimates store npl
capture noisily lrtest po npl
display as text "  lrtest po npl: _rc = " _rc
if _rc {
    capture noisily lrtest po npl, force
    display as text "  lrtest po npl, force: _rc = " _rc ", chi2(" r(df) ") = " %21.0g r(chi2)
}
quietly gologit2 y5 x1 x2 d2 d3
estimates store full_g
capture noisily lrtest po full_g, force
display as text "  lrtest po full, force: _rc = " _rc ", chi2(" r(df) ") = " %21.0g r(chi2)

* A negative predicted probability: a fully generalized fit with few rows
preserve
keep in 1/150
capture noisily gologit2 y5 x1 x2 d2 d3
display as text "  150 rows, fully generalized: _rc = " _rc
if _rc == 0 {
    predict double gp1 gp2 gp3 gp4 gp5
    quietly count if gp1 < 0 | gp2 < 0 | gp3 < 0 | gp4 < 0 | gp5 < 0
    display as text "  150 rows, fully generalized: rows with a negative predicted probability = " r(N)
}
restore

* An outcome whose cumulative curves cross: x2 raises P(y > 1) and lowers
* P(y > 4). Drawn with the cumulative probabilities made monotone, so the
* data are valid; a fully generalized fit can still give negative fitted
* probabilities at the extremes of x2.
preserve
set seed 20261030
generate double u_c = runiform()
generate double q1 = invlogit(2.2 + 1.5 * x2)
generate double q2 = min(q1, invlogit(1.0 + 0.5 * x2))
generate double q3 = min(q2, invlogit(-0.5 - 0.5 * x2))
generate double q4 = min(q3, invlogit(-2.2 - 1.5 * x2))
generate byte y_cross = 1 + (u_c < q1) + (u_c < q2) + (u_c < q3) + (u_c < q4)
tabulate y_cross
capture noisily gologit2 y_cross x2
display as text "  crossing outcome, fully generalized logit: _rc = " _rc
if _rc == 0 {
    predict double gp1 gp2 gp3 gp4 gp5
    quietly count if gp1 < 0 | gp2 < 0 | gp3 < 0 | gp4 < 0 | gp5 < 0
    display as text "  crossing outcome: rows with a negative predicted probability = " r(N)
    summarize gp1-gp5
}
capture noisily gologit2 y_cross x2, link(probit)
display as text "  crossing outcome, fully generalized probit: _rc = " _rc
restore

* ------------------------------------------------------------------ save
frame ores: save "`outdir'/19_stata_ordered_results.dta", replace
display as text "Done " c(current_date) " " c(current_time)
log close ord
