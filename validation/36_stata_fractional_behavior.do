* 36_stata_fractional_behavior.do
*
* Exploratory, for version 0.6 (fractional outcomes, Phase F0): how Stata's
* -fracreg logit- and -fracreg probit- parameterize the model and define the
* objective, label the fit statistic and define the pseudo R2; whether LR
* tests and estat ic are offered; the default vce and the vce options it
* accepts, with the multipliers and the bread recomputed in Mata; z or t
* inference and the model test; probability weights; margins; the or option;
* the outcome's range, binary, constant and interior-only outcomes;
* separation and nonexistence; and convergence. Also -glm, family(binomial)-
* on the same outcome, as the model-based alternative. Nothing it writes is
* a reference file, and it writes only to validation/output/, or to the
* folder named by the environment variable RAIDERMETRICS_REF_DIR when it is
* set (a rerun, which leaves the committed files untouched).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\36_stata_fractional_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none (fracreg, glm, margins, logit and probit are Stata's own).
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  validation/output/36_stata_fractional_behavior.log
*         validation/output/36_sim_fractional.dta       the data with y_frac
*                                                       and the edge variables
*         validation/output/36_stata_fractional_results.dta  long form: case,
*                                                       quantity, term, value,
*                                                       strvalue
*         validation/output/36_stata_fractional_edge.dta  part h, in the form
*                                                       of script 21's file
*         (each in <outdir>, the folder named by RAIDERMETRICS_REF_DIR,
*         instead of validation/output when it is set)
*
* The outcome y_frac, a share in [0, 1], is drawn so that
* E(y_frac | x) = mu = invlogit(x'b) exactly: with probability 0.2 (the
* indicator m_i < 0.2, m_i uniform) it is a Bernoulli draw, 1(U1 <= mu), and
* otherwise a beta draw with mean mu and precision 6, invibeta(6 mu,
* 6 (1 - mu), U2). Each of U1 and U2 is exactly uniform, by the cluster
* copula of the binary Monte Carlo (rho = 0.3): U = normal(sqrt(.3) a_g +
* sqrt(.7) e_i), with its own a_g and e_i, so each component has mean mu
* given x, and so has the mixture: 0.2 mu + 0.8 mu = mu. The intercept is
* solved before the draw so that the mean of mu is 0.25, which puts about
* 0.2 x 0.75 = 15% of the rows at 0 and 0.2 x 0.25 = 5% at 1; the beta
* draws are interior (asserted). Slopes: x1 0.5, x2 -0.4, Middle 0.3, High
* 0.6. Seeds (Stata's generator): 36261027 for the outcome, 36261028 for the
* edge variables. Both lie above every Stata seed in use (20261027, 20261029,
* 20261030, and 35261027 to 35261030; MULTINOMIAL_SPEC.md, Section 4).
*
* Models: y_frac on x1, x2 and f1, with f1 as the dummies d2 and d3 (for the
* Mata checks) or as i.f1 (for margins).
*
* Parts
*   a  parameterization and objective (Mata); the fit statistic's label;
*      pseudo R2 and e(ll_0); lrtest and estat ic
*   b  the default vce and the vce options; the multipliers and the bread
*      (observed or expected information), recomputed in Mata; e(V_modelbased);
*      glm, family(binomial) as the model-based alternative
*   c  z or t inference; the model test under each vce and its df
*   d  probability weights with each vce option
*   e  margins: dydx(*), discrete changes for i.f1, atmeans, margins f1;
*      with and without weights and clustering
*   f  the or option
*   g  the outcome: outside [0, 1], exactly binary (against logit and
*      probit with robust SEs), constant, no rows at 0 or 1
*   h  separation and nonexistence (script 21's machinery; each fit's
*      iteration log goes only to a temporary log, read for its messages
*      and counts, so this log stays small)
*   i  convergence: default tolerances against 1e-14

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
log using "`outdir'/36_stata_fractional_behavior.log", replace text name(fr)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tight tolerances: `TOL'"
which fracreg
which _fractional_estimates
which glm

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
    foreach q in b se z pvalue ll ul df {
        local i = rownumb(`T', "`q'")
        if `i' < . {
            forvalues j = 1/`k' {
                local tj : word `j' of `terms'
                frame post mres ("`case'") ("`q'") ("`tj'") (`T'[`i', `j']) ("")
            }
        }
    }
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank ic converged rc k df_r dispersion deviance phi {
        capture frame post mres ("`case'") ("`s'") ("") (e(`s')) ("")
    }
    foreach s in cmd vce vcetype chi2type wtype ml_method technique crittype opt {
        frame post mres ("`case'") ("`s'") ("") (.) ("`e(`s')'")
    }
    display as text "`case': e(cmd) = `e(cmd)', e(vce) = `e(vce)', e(vcetype) = `e(vcetype)', e(chi2type) = `e(chi2type)', e(wtype) = `e(wtype)', e(crittype) = `e(crittype)', e(ml_method) = `e(ml_method)', e(technique) = `e(technique)'"
    display as text "  test statistic row of r(table): `stat'; df row: " el(`T', rownumb(`T', "df"), 1) "; e(df_r) = " e(df_r)
    display as text "  N = " e(N) ", N_clust = " e(N_clust) ", ll = " %21.0g e(ll) ", ll_0 = " %21.0g e(ll_0) ", r2_p = " %21.0g e(r2_p)
    display as text "  chi2(" e(df_m) ") = " %21.0g e(chi2) ", p = " e(p) ", iterations = " e(ic) ", converged = " e(converged) ", e(rc) = " e(rc)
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
    tempname V
    matrix `V' = r(V)
    forvalues i = 1/`k' {
        forvalues j = 1/`k' {
            local ti : word `i' of `terms'
            local tj : word `j' of `terms'
            frame post mres ("`case'") ("V") ("`ti'|`tj'") (`V'[`i', `j']) ("")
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
    display as text "`case': chi2(" r(df) ") = " %21.0g r(chi2) ", p = " %21.0g r(p) ", F = " r(F)
end

* Run the command line after the case name under capture noisily, with a
* temporary text log, and record its return code and the lines it printed
* that carry a label, a statistic, a note or an error message, as quoted
* (not iteration lines). Reading the log clears r(), so r(table) is copied
* first and returned, for post_fit.
capture program drop crun
program define crun, rclass
    gettoken case 0 : 0
    display as text _n "---- `case': `0'"
    tempfile lf
    tempname RT
    quietly log using "`lf'.log", text name(lab) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `RT' = r(table)
    quietly log close lab
    tempname fh
    local k = 0
    local last ""
    file open `fh' using "`lf'.log", read text
    file read `fh' line
    while r(eof) == 0 {
        local t = strtrim(`"`macval(line)'"')
        if `"`macval(t)'"' != "" local last `"`macval(t)'"'
        if !ustrregexm(`"`macval(t)'"', "^Iteration") & ustrregexm(`"`macval(t)'"', "(likelihood|Pseudo R2|chi2|Prob >|Number of obs|Std\. err\.|[Nn]ote:|NOTE:|_cons estimates|Deviance|Pearson|AIC|BIC|Akaike|Bayesian|invalid|not allowed|not valid|does not vary|interval|should|LR test|robust|Robust|Variance|Scale|Link|Optimization|Warning|WARNING|convergence|converge|concave|backed up|completely determined|predicts|omitted|r\([0-9]+\);|Model|df|vce|Odds ratio|Coefficient|Dispersion)") {
            local ++k
            local t = usubstr(subinstr(`"`macval(t)'"', `"""', "'", .), 1, 244)
            frame post mres ("`case'") ("line`k'") ("") (.) (`"`macval(t)'"')
        }
        file read `fh' line
    }
    file close `fh'
    erase "`lf'.log"
    frame post mres ("`case'") ("rc") ("") (`rc') ("")
    if `rc' != 0 {
        local last = usubstr(subinstr(`"`macval(last)'"', `"""', "'", .), 1, 244)
        frame post mres ("`case'") ("last_line") ("") (.) (`"`macval(last)'"')
        display as text "  return code `rc'"
    }
    return scalar rc = `rc'
    capture return matrix table = `RT'
end

* -------------------------------------------------------------------- data
use "validation/data/sim_ols_pw.dta", clear
generate long row = _n
assert cluster_id[_n] >= cluster_id[_n - 1] if _n > 1
generate byte d2 = f1 == 2
generate byte d3 = f1 == 3
generate byte one = 1
summarize x1 x2 w
tabulate f1

matrix Bdes = (0.5, -0.4, 0.3, 0.6)
mata:
mata set matastrict off
X = st_data(., ("x1", "x2", "d2", "d3"))
bd = st_matrix("Bdes")'
a = logit(0.25)
for (it = 1; it <= 100; it++) {
    m = invlogit(X * bd :+ a)
    a = a - (mean(m) - 0.25) / mean(m :* (1 :- m))
}
m = invlogit(X * bd :+ a)
printf("intercept solved: %15.10f; mean of mu %12.10f\n", a, mean(m))
st_numscalar("A_DES", a)
st_store(., st_addvar("double", "mu"), m)
end

* The copulas: a_g then b_g (one each per cluster, in cluster order), then
* e_i, u_i and m_i (row order), so the draws depend on nothing but the seed
set seed 36261027
sort cluster_id row
by cluster_id: generate double a_g = rnormal() if _n == 1
by cluster_id: replace a_g = a_g[1]
by cluster_id: generate double b_g = rnormal() if _n == 1
by cluster_id: replace b_g = b_g[1]
sort row
generate double e_i = rnormal()
generate double u_i = rnormal()
generate double m_i = runiform()
generate double U1 = normal(sqrt(0.3) * a_g + sqrt(0.7) * e_i)
generate double U2 = normal(sqrt(0.3) * b_g + sqrt(0.7) * u_i)
generate double y_beta = invibeta(6 * mu, 6 * (1 - mu), U2)
assert y_beta > 0 & y_beta < 1
generate byte y_bern = U1 <= mu
generate double y_frac = cond(m_i < 0.2, y_bern, y_beta)
label variable y_frac "Share of financial assets held in stocks (simulated)"
count if y_frac == 0
display as text "rows at 0: " r(N) " (" %5.2f 100 * r(N) / _N "%)"
count if y_frac == 1
display as text "rows at 1: " r(N) " (" %5.2f 100 * r(N) / _N "%)"
count if y_frac > 0 & y_frac < 1
display as text "interior rows: " r(N)
summarize y_frac, detail
summarize y_beta if m_i >= 0.2
display as text "smallest interior value: " %21.0g r(min) "; largest: " %21.0g r(max)
tabulate f1, summarize(y_frac)
rpost data n_rows "" _N
quietly count if y_frac == 0
rpost data n_at0 "" r(N)
quietly count if y_frac == 1
rpost data n_at1 "" r(N)
quietly summarize y_frac
rpost data sum_y "" r(sum)
rpost data a_design "" scalar(A_DES)

* ===================================================== (a) to (d): the fits
display as text _n "==== (a) to (d): parameterization, objective, vce, inference, weights"

* The Mata machinery: e(b) has the columns of X with the constant last.
* q_i = y ln G + (1 - y) ln(1 - G); its first derivative in eta and minus
* its second, observed (h_obs, at y) and expected (h_exp, at y = G):
*   logit: q' = y - G, h_obs = h_exp = G (1 - G);
*   probit: with l1 = phi / Phi(eta) and l0 = phi / Phi(-eta),
*     q' = y l1 - (1 - y) l0, h_obs = y l1 (l1 + eta) + (1 - y) l0 (l0 - eta),
*     and h_exp is h_obs at y = Phi(eta), phi^2 / (Phi (1 - Phi)).
mata:
real colvector fr_lnG(real colvector e, string scalar link) {
    return(link == "logit" ? ln(invlogit(e)) : lnnormal(e))
}
real colvector fr_qd(real colvector e, real colvector y, string scalar link) {
    real colvector l1, l0
    if (link == "logit") return(y - invlogit(e))
    l1 = exp(lnnormalden(e) - lnnormal(e))
    l0 = exp(lnnormalden(e) - lnnormal(-e))
    return(y :* l1 - (1 :- y) :* l0)
}
real colvector fr_h(real colvector e, real colvector y, string scalar link) {
    real colvector l1, l0, G
    if (link == "logit") {
        G = invlogit(e)
        return(G :* (1 :- G))
    }
    l1 = exp(lnnormalden(e) - lnnormal(e))
    l0 = exp(lnnormalden(e) - lnnormal(-e))
    return(y :* l1 :* (l1 + e) + (1 :- y) :* l0 :* (l0 - e))
}
// An e() scalar, or missing when it is not set
real scalar fr_sc(string scalar nm) {
    real matrix v
    v = st_numscalar(nm)
    return(rows(v) ? v : .)
}
void fr_post(string scalar cn, string scalar q, real scalar v) {
    stata(sprintf(`"rpost %s %s "" %21.0g"', cn, q, v))
    printf("  %-34s %21.0g\n", q, v)
}
// After a fracreg or glm fit on y and the columns xv (constant last): the
// objective and gradient at e(b), the pseudo R2's definition, and e(V)
// against the candidate model-based, robust and clustered estimators
void fr_vchk(string scalar link, string scalar yv, string scalar xv, string scalar wv,
             string scalar cv, string scalar cn) {
    real matrix X, S, Sc, HO, HE, IO, IE, V, VM, M, info
    real colvector y, w, b, e, c, o, qd
    real scalar n, k, G, ll, ybar, W, ll0
    st_view(X, ., (tokens(xv), "one"), "touse_chk")
    y = st_data(., yv, "touse_chk")
    w = wv == "" ? J(rows(y), 1, 1) : st_data(., wv, "touse_chk")
    b = st_matrix("e(b)")'
    V = st_matrix("e(V)")
    n = rows(X)
    k = cols(X)
    e = X * b
    ll = sum(w :* (y :* fr_lnG(e, link) + (1 :- y) :* fr_lnG(-e, link)))
    W = sum(w)
    ybar = sum(w :* y) / W
    ll0 = W * (ybar * ln(ybar) + (1 - ybar) * ln(1 - ybar))
    printf("%s (%s): n = %g, k = %g\n", cn, link, n, k)
    fr_post(cn, "mata_ll", ll)
    fr_post(cn, "reldif_ll", reldif(ll, fr_sc("e(ll)")))
    fr_post(cn, "mata_ll0_closed", ll0)
    fr_post(cn, "reldif_ll0_closed", reldif(ll0, fr_sc("e(ll_0)")))
    fr_post(cn, "reldif_r2p_closed", reldif(1 - ll / ll0, fr_sc("e(r2_p)")))
    qd = fr_qd(e, y, link)
    S = X :* (w :* qd)
    fr_post(cn, "max_abs_gradient", max(abs(colsum(S))))
    HO = cross(X, w :* fr_h(e, y, link), X)
    HE = cross(X, w :* fr_h(e, (link == "logit" ? y : normal(e)), link), X)
    IO = invsym(HO)
    IE = invsym(HE)
    fr_post(cn, "mreldif_HO_HE", mreldif(HO, HE))
    fr_post(cn, "mreldif_V_oim_obs", mreldif(V, IO))
    fr_post(cn, "mreldif_V_oim_exp", mreldif(V, IE))
    fr_post(cn, "mreldif_V_pearson_obs", mreldif(V, IO * sum(w :* (y - (link == "logit" ? invlogit(e) : normal(e))):^2 :/ ((link == "logit" ? invlogit(e) :* (1 :- invlogit(e)) : normal(e) :* normal(-e)))) / (n - k)))
    VM = st_matrix("e(V_modelbased)")
    if (rows(VM)) {
        fr_post(cn, "mreldif_Vmb_obs", mreldif(VM, IO))
        fr_post(cn, "mreldif_Vmb_exp", mreldif(VM, IE))
    }
    if (cv == "") {
        M = cross(S, S)
        fr_post(cn, "mreldif_V_rob_obs_1", mreldif(V, IO * M * IO))
        fr_post(cn, "mreldif_V_rob_obs_n_n1", mreldif(V, IO * M * IO * n / (n - 1)))
        fr_post(cn, "mreldif_V_rob_obs_n_nk", mreldif(V, IO * M * IO * n / (n - k)))
        fr_post(cn, "mreldif_V_rob_exp_n_n1", mreldif(V, IE * M * IE * n / (n - 1)))
        fr_post(cn, "mreldif_V_rob_exp_1", mreldif(V, IE * M * IE))
    }
    else {
        c = st_data(., cv, "touse_chk")
        o = order(c, 1)
        info = panelsetup(c[o], 1)
        Sc = panelsum(S[o, .], info)
        G = rows(Sc)
        M = cross(Sc, Sc)
        fr_post(cn, "G", G)
        fr_post(cn, "mreldif_V_cl_obs_1", mreldif(V, IO * M * IO))
        fr_post(cn, "mreldif_V_cl_obs_G", mreldif(V, IO * M * IO * G / (G - 1)))
        fr_post(cn, "mreldif_V_cl_obs_G_nk", mreldif(V, IO * M * IO * G / (G - 1) * (n - 1) / (n - k)))
        fr_post(cn, "mreldif_V_cl_exp_G", mreldif(V, IE * M * IE * G / (G - 1)))
    }
}
end

* One fit and its checks. Arguments: case, link, se (robust, cluster), the
* weight variable ("" for none), the command options beyond the vce
capture program drop frfit
program define frfit
    args case link se wv
    local wexp ""
    if "`wv'" != "" local wexp "[pweight = `wv']"
    local vce = cond("`se'" == "cluster", "vce(cluster cluster_id)", cond("`se'" == "robust", "vce(robust)", ""))
    crun `case' fracreg `link' y_frac x1 x2 d2 d3 `wexp', `vce'
    if r(rc) == 0 {
        tempname RT
        matrix `RT' = r(table)
        quietly ereturn display
        post_fit `case'
        capture drop touse_chk
        generate byte touse_chk = e(sample)
        local cv = cond("`se'" == "cluster", "cluster_id", "")
        mata: fr_vchk("`link'", "y_frac", "x1 x2 d2 d3", "`wv'", "`cv'", "`case'")
        drop touse_chk
    }
end

foreach link in logit probit {
    display as text _n "==== `link'"
    * The default vce: no vce() option
    frfit `link'_default `link' none ""
    * vce(robust) and vce(cluster)
    frfit `link'_robust `link' robust ""
    frfit `link'_cluster `link' cluster ""
    * vce(oim): refused?
    crun `link'_oim fracreg `link' y_frac x1 x2 d2 d3, vce(oim)
    * vce(opg), bootstrap and jackknife accepted? (rc only)
    crun `link'_opg fracreg `link' y_frac x1 x2 d2 d3, vce(opg)
    * (d) probability weights: no vce(), robust, cluster, oim
    frfit `link'_pw_default `link' none w
    frfit `link'_pw_robust `link' robust w
    frfit `link'_pw_cluster `link' cluster w
    crun `link'_pw_oim fracreg `link' y_frac x1 x2 d2 d3 [pweight = w], vce(oim)
    * Other weight types: fweight and iweight (rc and the label only)
    generate int wf = 1 + mod(row, 3)
    crun `link'_fw fracreg `link' y_frac x1 x2 d2 d3 [fweight = wf]
    crun `link'_iw fracreg `link' y_frac x1 x2 d2 d3 [iweight = w]
    drop wf

    * (c) the model test, reproduced by test
    quietly fracreg `link' y_frac x1 x2 d2 d3, vce(robust)
    quietly test x1 x2 d2 d3
    post_test `link'_robust_test
    quietly fracreg `link' y_frac x1 x2 d2 d3, vce(cluster cluster_id)
    quietly test x1 x2 d2 d3
    post_test `link'_cluster_test

    * (a) lrtest and estat ic after fracreg
    quietly fracreg `link' y_frac x1 x2 d2 d3
    estimates store full
    quietly fracreg `link' y_frac x2 d2 d3
    estimates store nox1
    crun `link'_lrtest lrtest full nox1
    crun `link'_lrtest_force lrtest full nox1, force
    quietly estimates restore full
    crun `link'_estat_ic estat ic
    quietly estimates restore full
    crun `link'_estat_gof estat gof
    estimates drop full nox1

    * (b) glm, family(binomial) on the fractional outcome: the model-based
    * alternative. Default (ml, oim); irls (eim); scale(x2); vce(robust);
    * vce(cluster); weights
    local glmlink = cond("`link'" == "logit", "logit", "probit")
    foreach g in oim eim x2 robust cluster pw_robust pw_cluster {
        local opt ""
        local wexp ""
        local wv ""
        local cv ""
        if "`g'" == "eim" local opt "irls"
        if "`g'" == "x2" local opt "scale(x2)"
        if "`g'" == "robust" local opt "vce(robust)"
        if "`g'" == "cluster" {
            local opt "vce(cluster cluster_id)"
            local cv "cluster_id"
        }
        if "`g'" == "pw_robust" {
            local opt "vce(robust)"
            local wexp "[pweight = w]"
            local wv "w"
        }
        if "`g'" == "pw_cluster" {
            local opt "vce(cluster cluster_id)"
            local wexp "[pweight = w]"
            local wv "w"
            local cv "cluster_id"
        }
        crun glm_`link'_`g' glm y_frac x1 x2 d2 d3 `wexp', family(binomial) link(`glmlink') `opt'
        if r(rc) == 0 {
            quietly ereturn display
            post_fit glm_`link'_`g'
            capture drop touse_chk
            generate byte touse_chk = e(sample)
            mata: fr_vchk("`link'", "y_frac", "x1 x2 d2 d3", "`wv'", "`cv'", "glm_`link'_`g'")
            drop touse_chk
        }
    }
    crun glm_`link'_pw_oim glm y_frac x1 x2 d2 d3 [pweight = w], family(binomial) link(`glmlink') vce(oim)
}

* ============================================================ (e) margins
display as text _n "==== (e) margins (and the same fits at 1e-14, for part i)"
foreach link in logit probit {
    foreach cfg in robust cluster pw_robust pw_cluster glm_oim glm_pw_robust {
        foreach tol in default tight {
            local wexp ""
            local vce "vce(robust)"
            if strpos("`cfg'", "cluster") local vce "vce(cluster cluster_id)"
            if strpos("`cfg'", "pw_") local wexp "[pweight = w]"
            if "`cfg'" == "glm_oim" local vce ""
            local topt = cond("`tol'" == "tight", "`TOL'", "")
            local case "m_`link'_`cfg'_`tol'"
            if substr("`cfg'", 1, 4) == "glm_" {
                quietly glm y_frac x1 x2 i.f1 `wexp', family(binomial) link(`link') `vce' `topt'
            }
            else {
                quietly fracreg `link' y_frac x1 x2 i.f1 `wexp', `vce' `topt'
            }
            quietly ereturn display
            post_fit `case'
            tempname B_`tol' V_`tol'
            matrix B_`tol' = e(b)
            matrix V_`tol' = e(V)
            scalar LL_`tol' = e(ll)
            scalar CHI_`tol' = e(chi2)
            quietly margins, dydx(*)
            post_margins `case'_ame
            matrix AB_`tol' = r(b)
            matrix AV_`tol' = r(V)
            quietly margins, dydx(*) atmeans
            post_margins `case'_mem
            matrix at = r(at)
            local atn : colnames at
            forvalues j = 1/`=colsof(at)' {
                local a : word `j' of `atn'
                rpost `case'_mem at "`a'" at[1,`j']
            }
            quietly margins f1
            post_margins `case'_pm
            matrix PB_`tol' = r(b)
            matrix PV_`tol' = r(V)
        }
        * (i) default against tight
        local c "conv_`link'_`cfg'"
        rpost `c' mreldif_b "" mreldif(B_default,B_tight)
        rpost `c' mreldif_V "" mreldif(V_default,V_tight)
        matrix DV_d = vecdiag(V_default)
        matrix DV_t = vecdiag(V_tight)
        rpost `c' mreldif_var "" mreldif(DV_d,DV_t)
        rpost `c' reldif_ll "" reldif(LL_default,LL_tight)
        rpost `c' reldif_chi2 "" reldif(CHI_default,CHI_tight)
        rpost `c' mreldif_ame "" mreldif(AB_default,AB_tight)
        rpost `c' mreldif_ame_V "" mreldif(AV_default,AV_tight)
        rpost `c' mreldif_pm "" mreldif(PB_default,PB_tight)
        display as text "`c': b " %9.3g mreldif(B_default, B_tight) ", V " %9.3g mreldif(V_default, V_tight) ///
            ", ll " %9.3g reldif(LL_default, LL_tight) ", chi2 " %9.3g reldif(CHI_default, CHI_tight) ///
            ", AME " %9.3g mreldif(AB_default, AB_tight) ", AME V " %9.3g mreldif(AV_default, AV_tight) ///
            ", PM " %9.3g mreldif(PB_default, PB_tight)
    }
}

* Default margins output once, for its notes (discrete change, at())
quietly fracreg logit y_frac x1 x2 i.f1
crun margins_notes margins, dydx(*)
quietly fracreg logit y_frac x1 x2 i.f1
crun margins_notes_atmeans margins, dydx(*) atmeans

* ============================================================== (f) the or option
display as text _n "==== (f) or"
quietly fracreg logit y_frac x1 x2 i.f1
matrix BL = e(b)
matrix VL = e(V)
crun or_logit fracreg logit y_frac x1 x2 i.f1, or
post_fit or_logit
matrix T = r(table)
mata: T = st_matrix("T"); B = st_matrix("BL"); V = st_matrix("VL"); ///
    ok = (B :!= 0); ///
    printf("or: mreldif(exp(b)) %9.3g, mreldif(exp(b) se) %9.3g\n", mreldif(select(T[1, .], ok), select(exp(B), ok)), mreldif(select(T[2, .], ok), select(exp(B) :* sqrt(diagonal(V))', ok))); ///
    stata(sprintf("rpost or_logit mreldif_or_b %s %21.0g", `""""', mreldif(select(T[1, .], ok), select(exp(B), ok)))); ///
    stata(sprintf("rpost or_logit mreldif_or_se %s %21.0g", `""""', mreldif(select(T[2, .], ok), select(exp(B) :* sqrt(diagonal(V))', ok))))
crun or_probit fracreg probit y_frac x1 x2 i.f1, or

* =========================================================== (g) the outcome
display as text _n "==== (g) the outcome"
* Outside [0, 1]
generate double y_hi = cond(row == 1, 1.2, y_frac)
generate double y_lo = cond(row == 1, -0.1, y_frac)
generate double y_pct = 100 * y_frac
generate double y_eps_hi = cond(row == 1, 1 + 1e-9, y_frac)
generate double y_eps_lo = cond(row == 1, -1e-9, y_frac)
generate double y_eps_hi7 = cond(row == 1, 1 + 1e-7, y_frac)
foreach link in logit probit {
    foreach v in y_hi y_lo y_pct y_eps_hi y_eps_lo y_eps_hi7 {
        crun g_`link'_`v' fracreg `link' `v' x1 x2 i.f1
        if r(rc) == 0 post_fit g_`link'_`v'
    }
}
* Exactly binary: y_bern (every row's Bernoulli draw), against logit and
* probit with robust and clustered SEs
foreach link in logit probit {
    foreach se in robust cluster {
        local vce = cond("`se'" == "cluster", "vce(cluster cluster_id)", "vce(robust)")
        quietly fracreg `link' y_bern x1 x2 i.f1, `vce'
        quietly ereturn display
        post_fit g_`link'_bin_frac_`se'
        matrix FB = e(b)
        matrix FV = e(V)
        scalar FLL = e(ll)
        scalar FCHI = e(chi2)
        quietly `link' y_bern x1 x2 i.f1, `vce'
        quietly ereturn display
        post_fit g_`link'_bin_ml_`se'
        rpost g_`link'_bin_`se' mreldif_b "" mreldif(FB,e(b))
        rpost g_`link'_bin_`se' mreldif_V "" mreldif(FV,e(V))
        rpost g_`link'_bin_`se' reldif_ll "" reldif(FLL,e(ll))
        rpost g_`link'_bin_`se' reldif_chi2 "" reldif(FCHI,e(chi2))
        display as text "binary y, `link' `se': fracreg against `link': b " %9.3g mreldif(FB, e(b)) ", V " %9.3g mreldif(FV, e(V)) ", ll " %9.3g reldif(FLL, e(ll)) ", chi2 " %9.3g reldif(FCHI, e(chi2))
    }
    * The model-based variance on a 0/1 outcome: fracreg's e(V_modelbased)
    * against logit's (probit's) OIM e(V), both at 1e-14 (glm's below)
    quietly `link' y_bern x1 x2 i.f1, `TOL'
    quietly ereturn display
    post_fit g_`link'_bin_ml_oim_tight
    matrix VOIM = e(V)
    quietly fracreg `link' y_bern x1 x2 i.f1, `TOL'
    quietly ereturn display
    post_fit g_`link'_bin_frac_tight
    matrix VMB_`link' = e(V_modelbased)
    rpost g_`link'_bin_tight mreldif_Vmb_oim "" mreldif(VMB_`link',VOIM)
    display as text "binary y, `link', 1e-14: fracreg's e(V_modelbased) against `link''s OIM e(V) " %9.3g mreldif(VMB_`link', VOIM)
}
* ... and against glm's OIM e(V). glm runs after every clustered fit of this
* part: run inside the loop above, it changed the last digits (at most
* 1.2e-13 relative) of the probit's clustered fits that followed, presumably
* by advancing sort's random tie-breaking and so the summation order within
* clusters
foreach link in logit probit {
    quietly glm y_bern x1 x2 i.f1, family(binomial) link(`link') `TOL'
    matrix VGLM = e(V)
    rpost g_`link'_bin_tight mreldif_Vmb_glm "" mreldif(VMB_`link',VGLM)
    display as text "binary y, `link', 1e-14: fracreg's e(V_modelbased) against glm's OIM e(V) " %9.3g mreldif(VMB_`link', VGLM)
}
* Constant outcomes
generate double y_c03 = 0.3
generate byte y_c0 = 0
generate byte y_c1 = 1
* No rows at 0 or 1
generate double y_int = 0.01 + 0.98 * y_frac
foreach link in logit probit {
    foreach v in y_c03 y_c0 y_c1 y_int {
        crun g_`link'_`v' fracreg `link' `v' x1 x2 i.f1
        if r(rc) == 0 post_fit g_`link'_`v'
    }
}
drop y_hi y_lo y_pct y_eps_hi y_eps_lo y_eps_hi7 y_c03 y_c0 y_c1

* ================================================= (h) separation (script 21)
display as text _n "==== (h) separation and nonexistence"
capture frame drop F_edge
frame create F_edge str24 case str4 data str12 model str8 link str8 se_type str10 weights str8 tol ///
    str6 block str40 term str40 col str24 quantity double value str244 strvalue

capture program drop setc
program define setc
    args case data model link se wt tol
    global C_case "`case'"
    global C_data "`data'"
    global C_model "`model'"
    global C_link "`link'"
    global C_se "`se'"
    global C_wt "`wt'"
    global C_tol "`tol'"
end

capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_data") ("$C_model") ("$C_link") ("$C_se") ("$C_wt") ("$C_tol") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "^([0-9]+)[a-z]*\.(.+)$") local nm = ustrregexs(1) + "." + ustrregexs(2)
    return local name "`nm'"
end

capture program drop post_table
program define post_table
    args block T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            prow `block' "`r(name)'" "" `q' `T'[`i',`j']
        }
    }
end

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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|completely determined|predict|not allowed|omitted|cannot be computed|invalid|does not vary|r\([0-9]+\);)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            prow msg "" "" line`k' . `"`macval(t)'"'
            display as text `"  message: `macval(t)'"'
        }
    }
    file close `fh'
    prow msg "" "" n_not_concave `nc'
    prow msg "" "" n_backed_up `bu'
    display as text "  iteration lines marked (not concave): `nc'; (backed up): `bu'"
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        prow msg "" "" last_line . `"`macval(last)'"'
    }
end

capture program drop rclear
program define rclear, rclass
    return clear
end

* Run the command line `0' under capture noisily and record it (script 21's
* efit): the return code, the messages, and, when the return code is 0 or
* the command still posted e(b), r(table), the e() results, the omitted
* terms, the rank of e(V), the largest |b| and SE, and the time taken. The
* script's log is switched off while the command runs, so its iteration log
* (16,000 lines for some separation fits) goes only to the temporary log that
* emsgs reads; the coefficient table and the messages are shown afterwards.
capture program drop efit
program define efit
    display as text _n "==== $C_case ($C_link, $C_tol): `0'"
    tempfile msgfile
    tempname T B
    ereturn clear
    rclear
    timer clear 1
    timer on 1
    quietly log off fr
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `T' = r(table)
    quietly log close msgs
    quietly log on fr
    timer off 1
    quietly timer list 1
    prow fit "" "" seconds r(t1)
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
    matrix `B' = e(b)
    post_table coef `T'
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank converged ic rc {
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
    mata: st_numscalar("E_RANK_V", rank(st_matrix("e(V)"))); ///
        st_numscalar("E_MAXB", max(abs(st_matrix("e(b)")))); ///
        st_numscalar("E_MAXSE", max(sqrt(diagonal(st_matrix("e(V)")))))
    prow fit "" "" rank_V scalar(E_RANK_V)
    prow fit "" "" max_abs_b scalar(E_MAXB)
    prow fit "" "" max_se scalar(E_MAXSE)
    display as text "  N = " e(N) ", converged = " e(converged) ", e(rc) = " e(rc) ", iterations = " e(ic) ", rank of e(V) = " ///
        scalar(E_RANK_V) " of " colsof(`B') ", max |b| = " %12.4g scalar(E_MAXB) ", max SE = " %12.4g scalar(E_MAXSE) ///
        "; ll = " %21.0g e(ll) "; omitted:`omitted'"
    ereturn display
end

* The edge variables: deterministic functions of y_frac, the data and the
* row order, except xz's and xp's positive values (from x1 and x2). Z, I and
* O mark the rows at 0, interior and at 1.
set seed 36261028
generate byte Z = y_frac == 0
generate byte O = y_frac == 1
generate byte I = !Z & !O
sort row
bysort Z O (row): generate long rk = _n
sort row
* h1 x_zero_at0: xz = 0 exactly where y = 0, positive elsewhere, on the
*    rows with y < 1 (every positive-y row interior): finite by the theory
generate double xz = cond(Z, 0, exp(x1))
* h1b x_zero_int: xp = 0 on every interior row and every row at 1, positive
*    on every row at 0: infinite (the direction -xp)
generate double xp = cond(Z, exp(x2), 0)
* h2 x_split: every interior row at xs = 0, the rows at 0 below, at 1 above:
*    infinite; h2b x_split1: the first interior row at 0.5: finite; h2c
*    x_split_noint: the rows at 0 or 1 only (binary, complete): infinite
generate double xs = cond(I, 0, cond(Z, -exp(x1), exp(x2)))
generate double xs1 = cond(I & rk == 1, 0.5, xs)
* h3 f_zero: a level (4) of 40 rows all at 0; h4 f_one: 30 rows all at 1;
*    h5 f_mixed01: 20 rows at 0 and 20 at 1, no interior row (finite);
*    h5b f_both: level 4 = 20 rows at 0, level 5 = 20 rows at 1 (infinite,
*    two directions); h6 f_rare: level 4 = 40 rows at 0 and one interior
*    row (finite)
generate byte fz = cond(Z & rk <= 40, 4, f1)
generate byte fo = cond(O & rk <= 30, 4, f1)
generate byte fm = cond((Z | O) & rk <= 20, 4, f1)
generate byte fb = cond(Z & rk <= 20, 4, cond(O & rk <= 20, 5, f1))
generate byte fr = cond((Z & rk <= 40) | (I & rk == 1), 4, f1)
* h7 comb: xa - xb = s, s = 0 on interior rows, below 0 on rows at 0, above
*    on rows at 1; each of xa and xb varies on the interior rows, so no single
*    column separates: infinite. h7b comb1: one interior row with s = 0.5:
*    finite
generate double s = cond(I, 0, cond(Z, -(1 + abs(x2)), 1 + abs(x2)))
generate double s1 = cond(I & rk == 1, 0.5, s)
generate double xa = x1 + 0.5 * s
generate double xb = x1 - 0.5 * s
generate double xa1 = x1 + 0.5 * s1
generate double xb1 = x1 - 0.5 * s1
foreach v in xz xp xs xs1 s s1 {
    quietly summarize `v'
    rpost edge_data sum_`v' "" r(sum)
}
foreach v in fz fo fm fb fr {
    tabulate `v' Z if !I
}
compress
save "`outdir'/36_sim_fractional.dta", replace

foreach link in logit probit {
    foreach tol in default tight {
        local topt = cond("`tol'" == "tight", "`TOL'", "")
        setc x_zero_at0 frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xz x2 i.f1 if y_frac < 1, `topt'
        setc x_zero_int frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xp x1 x2 i.f1, `topt'
        setc x_split frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xs x1 x2 i.f1, `topt'
        setc x_split1 frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xs1 x1 x2 i.f1, `topt'
        setc x_split_noint frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xs x1 x2 i.f1 if !I, `topt'
        setc x_split_noint_ml frac `link' `link' oim none `tol'
        efit `link' y_frac xs x1 x2 i.f1 if !I, `topt'
        setc f_zero frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1 x2 i.fz, `topt'
        setc f_one frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1 x2 i.fo, `topt'
        setc f_mixed01 frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1 x2 i.fm, `topt'
        setc f_both frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1 x2 i.fb, `topt'
        setc f_rare frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1 x2 i.fr, `topt'
        setc comb frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xa xb x2 i.f1, `topt'
        setc comb1 frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac xa1 xb1 x2 i.f1, `topt'
    }
}

* Negative controls nc1 and nc2: row 1 duplicated (first) with x1 = -200 and
* y_frac = 0, whose fitted value is numerically 0 (the slope of x1 is
* positive); nc2 with x1 multiplied by 1e5. Both finite.
preserve
expand 2 if row == 1, generate(dup)
replace x1 = -200 if dup
replace y_frac = 0 if dup
gsort -dup row
generate double x1e5 = x1 * 1e5
foreach link in logit probit {
    foreach tol in default tight {
        local topt = cond("`tol'" == "tight", "`TOL'", "")
        setc nc1 frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1 x2 i.f1, `topt'
        setc nc2 frac fracreg `link' robust none `tol'
        efit fracreg `link' y_frac x1e5 x2 i.f1, `topt'
    }
}
restore

frame F_edge {
    compress
    save "`outdir'/36_stata_fractional_edge.dta", replace
}

frame mres {
    compress
    save "`outdir'/36_stata_fractional_results.dta", replace
}

display as text _n "Done: " c(current_date) " " c(current_time)
log close fr
