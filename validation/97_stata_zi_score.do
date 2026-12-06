* 97_stata_zi_score.do
*
* The Stata references for the score test for zero inflation in Negative
* Binomial Regression (EXTENSIONS_SPEC.md, Sections 6 and 7.1, pipeline 97;
* S0's decisions): the test of the negative binomial model against a
* zero-inflated one whose probability of an excess zero is linear in the
* candidates (an identity link, so the null is interior and the test
* two-sided), from the NB2 and NB1 fits only, by the do-file's own
* computation in Mata (S0 carried item 5), on the bundled sim_count and on
* script 97a's data; zinbscore 1.0.2 as a reported cross-check (decision
* 13; D-10). It runs once: its file is a reference file, written without
* replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\97_stata_zi_score.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: zinbscore 1.0.2, read from the ado folder of
* validation/stata_ado_lib.do and checked against its recorded SHA-256
* (rm_check_ado; EXTENSIONS_SPEC.md, Section 7.1), for the cross-check only.
* Shared programs: validation/terms_stata_lib.do (the long-form rows, tcanon)
* and the evaluator cntml of validation/45a_stata_count_ml.do (run with -do-,
* as scripts 45 and 46 run it).
*
* Reads   <datadir>/sim_zi_score.dta (script 97a); <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data; and
*         validation/data/sim_count.dta (script 44, the bundled data)
* Writes  <refdir>/stata_zi_score.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log, 97_stata_zi_score.log, to
*         validation/output, or to the same folder when RAIDERMETRICS_REF_DIR
*         is set
*
* The fits, on the rows where the outcome, the count equation's variables,
* the exposure and every candidate are observed: NB2 by nbreg at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), polished by cntml's
* Newton steps (its standardized gradient below 1e-10); NB1 by nbreg,
* dispersion(constant) at the same tolerances (cntml has no NB1). NB1 is
* unavailable when its ln P(y = 0) is below -709 in some row (S0, Section
* 3.3). The baseline: the larger log likelihood, NB2 on a tie or when NB1 is
* unavailable (S0-2).
* The test (S0, Section 1.1), in Mata at the chosen baseline: s_i = 1(y_i = 0)
* / f0_i - 1; U = sum z_i s_i; every information block expected:
*   I_gg = sum (1 - f0)/f0 z z'; I_g,nuisance = sum z (d ln f0 / d(eta,
*   theta))' x-expanded;
*   NB2 (theta = ln alpha, m = 1/alpha): I_eta eta = mu/(1 + alpha mu),
*     I_eta theta = 0, I_theta theta = m^2 E[S2] - mu/(1 + alpha mu),
*     S2 = sum_{j<y} (m + j)^-2;
*   NB1 (theta = ln delta, r = mu/delta, c = ln(1 + delta)): J = r^2 E[S2],
*     S2 = sum_{j<y} (r + j)^-2; I_eta eta = J, I_eta theta = r delta/(1 +
*     delta) - J, I_theta theta = J - r delta/(1 + delta);
*   E[S2] = sum_{j>=0} P(y > j) (m + j)^-2 (or (r + j)^-2), the survival
*   form, with P(y > j) the reverse cumulative sum of the pmf, computed by
*   its recursion up to the first y beyond the mean whose probability is
*   below 1e-22;
*   V = I_gg - I_gn I_nn^-1 I_ng; LM = U'V^-1 U on q df (the candidates and
*   the constant); z(_cons) = U_1 / sqrt(V_11); each column's one-step
*   z = (V^-1 U)_k / sqrt((V^-1)_kk); each term of two or more columns
*   W = gt_S' [(V^-1)_SS]^-1 gt_S on |S| df (S0-7). The guard's statistics
*   (S0 carried item 1): n0 = #(y = 0), E0 = sum f0, h_max = max_i
*   (1 - f0_i)/f0_i z_i' I_gg^-1 z_i, n_eff = (sum h)^2 / sum h^2.
* Cases (spec: data, outcome, count equation, exposure, candidates):
*   readme  sim_count late_payments_zi, x1 x2 i.f1, months_observed;
*           x1 x2 i.f1 w (S0-i, the README example)
*   lp      sim_count late_payments, the same
*   nb2     97a y_nb2, x1 x2 i.f, months; z1 z2 zb i.zf
*   nb1     y_nb1, the same (NB1 the better baseline)
*   few     y_few, the same (few zeros: the guard's statistics)
*   none    y_nb2, no candidate (the constant alone, q = 1)
*   terms   y_nb2; z1 z2 c.z1#c.z2 c.z1#c.z1 i.zf i.zf#c.z2 lnzpos (terms as
*           candidates, decision 17; lnzpos = ln(zpos))
*   miss    y_nb2; zmiss z2 (zmiss missing in 30 rows: the test's rows)
*   col     y_nb2; z1 zcol z2 (zcol = 2 z1 + 1, collinear: dropped, _rmcoll)
*   deg     y_nb2; z1 i.zdeg (a level whose rows are all positive)
*   big     y_big, x1 x2 i.f, months_big; z1 z2 (NB1 unavailable)
*   zinb    y_zinb; z1 z2 zb i.zf (real inflation along z1)
* Blocks: fit (N; ll of each baseline, quantities ll_nb2, ll_nb1; chosen 1
* NB2, 2 NB1; nb1_ok), zs (term all: stat, df, p; _cons: z, p; each
* candidate column: z, p; each term of two or more columns: stat, df, p),
* zsg (n0, E0, hmax, neff), zs_nb2 and zs_nb1 (the LM and z(_cons) under
* each baseline, the latter when NB1 is available).
* Cross-checks, reported (x_ blocks, not judged by the decision rule):
*   x_zb       zinbscore, dispersion(best), where its syntax allows (no
*              interaction): lm, z_int, lm_mean, lm_constant, ll_mean,
*              ll_constant, chosen (1 mean, 2 constant), or its return code
*   x_exact    S0's exact check: the Mata above evaluated at the estimates of
*              zinbscore's own fits (nbreg, offset(ln exposure),
*              dispersion(mean|constant), iterate(300), default tolerances),
*              quantity mine, beside zinbscore's (quantity zinbscore), for
*              lm and z_int of each baseline; 97c judges these pairs under
*              the decision rule
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
global T97_TOL "`TOL'"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
global T_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_zi_score.dta"
if _rc == 0 {
    display as error "`refdir'/stata_zi_score.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/97_stata_zi_score.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; tolerances `TOL'"
include validation/stata_ado_lib.do
* zinbscore 1.0.2 (EXTENSIONS_SPEC.md, Section 7.1): z/zinbscore.ado
local sha_zinbscore "31523ea494641a14a45314d2a82900ac2973e86dbc3a22b328683a7195970071"
rm_check_ado zinbscore `sha_zinbscore' `adodir'
which nbreg
which zinbscore
include validation/terms_stata_lib.do
do validation/45a_stata_count_ml.do
global T_FAM nbreg
global T_MODEL zscore
global T_CASE oim

mata:
// E[sum_{j<y} (s + j)^-2] for one row, y negative binomial with P(0) = p0
// and pmf ratio P(y+1)/P(y) = (y + s)/(y + 1) q: the survival form
real scalar zs_es2(real scalar s, real scalar lp0, real scalar q, real scalar mu)
{
    real colvector p, S
    real scalar y, py, n
    n = 256
    p = J(n, 1, 0)
    py = exp(lp0)
    y = 0
    p[1] = py
    while (y < mu + 10 | py >= 1e-22) {
        py = py * (y + s) / (y + 1) * q
        y++
        if (y + 1 > rows(p)) p = p \ J(rows(p), 1, 0)
        p[y + 1] = py
    }
    p = p[1::(y + 1)]
    // P(Y > j), j = 0 .. y - 1: the reverse cumulative sums
    S = runningsum(p[rows(p)::1])[rows(p)::1]
    S = S[2::rows(S)]
    return(sum(S :/ ((s :+ (0::(rows(S) - 1))) :^ 2)))
}

// The test at a baseline: y, X (with the constant last), Z (the constant
// first), the offset, b (X's coefficients), th (ln alpha or ln delta),
// disp ("mean" NB2, "constant" NB1). Results to Stata matrices ZS_*
void zs_test(real colvector y, real matrix X, real matrix Z, real colvector off, real colvector b, real scalar th,
             string scalar disp)
{
    real colvector mu, lf0, dleta, dlth, s, r1, ieta, ietath, ithth, h, gt, se, zc
    real matrix Igg, Ign, Inn, V, Vi, Iggi
    real scalar n, i, al, m, dl, c, LM
    n = rows(y)
    mu = exp(X * b + off)
    ieta = J(n, 1, 0); ietath = J(n, 1, 0); ithth = J(n, 1, 0)
    if (disp == "mean") {
        al = exp(th); m = 1 / al
        lf0 = -m :* ln1p(al :* mu)
        dleta = -mu :/ (1 :+ al :* mu)
        dlth = m :* (ln1p(al :* mu) - al :* mu :/ (1 :+ al :* mu))
        ieta = mu :/ (1 :+ al :* mu)
        for (i = 1; i <= n; i++) ithth[i] = m^2 * zs_es2(m, lf0[i], al * mu[i] / (1 + al * mu[i]), mu[i]) - mu[i] / (1 + al * mu[i])
    }
    else {
        dl = exp(th); c = ln1p(dl)
        r1 = mu :/ dl
        lf0 = -r1 :* c
        dleta = -r1 :* c
        dlth = r1 :* c - mu :/ (1 + dl)
        for (i = 1; i <= n; i++) {
            ieta[i] = r1[i]^2 * zs_es2(r1[i], lf0[i], dl / (1 + dl), mu[i])
        }
        ietath = r1 :* dl :/ (1 + dl) - ieta
        ithth = ieta - r1 :* dl :/ (1 + dl)
    }
    // (1 - f0)/f0 = expm1(-ln f0); s = 1(y = 0)/f0 - 1
    s = (y :== 0) :* exp(-lf0) :- 1
    Igg = quadcross(Z, expm1(-lf0), Z)
    Ign = (quadcross(Z, dleta, X), quadcross(Z, dlth))
    Inn = (quadcross(X, ieta, X), quadcross(X, ietath) \ quadcross(ietath, X), quadsum(ithth))
    V = Igg - Ign * invsym(Inn) * Ign'
    V = (V + V') / 2
    Vi = invsym(V)
    st_matrix("ZS_U", quadcross(Z, s)')
    LM = quadcross(Z, s)' * Vi * quadcross(Z, s)
    st_numscalar("ZS_LM", LM)
    st_numscalar("ZS_ZINT", quadsum(Z[., 1] :* s) / sqrt(V[1, 1]))
    gt = Vi * quadcross(Z, s)
    se = sqrt(diagonal(Vi))
    zc = gt :/ se
    st_matrix("ZS_Z", zc')
    st_matrix("ZS_GT", gt')
    st_matrix("ZS_VI", Vi)
    Iggi = invsym(Igg)
    h = expm1(-lf0) :* rowsum((Z * Iggi) :* Z)
    st_numscalar("ZS_N0", sum(y :== 0))
    st_numscalar("ZS_E0", quadsum(exp(lf0)))
    st_numscalar("ZS_HMAX", max(h))
    st_numscalar("ZS_NEFF", quadsum(h)^2 / quadsum(h :^ 2))
    st_numscalar("ZS_MINLF0", min(lf0))
}

// the joint statistic of the columns idx (1-based in Z, the constant first)
real scalar zs_joint(real rowvector idx)
{
    real colvector g
    real matrix Vi
    g = st_matrix("ZS_GT")[idx]'
    Vi = st_matrix("ZS_VI")[idx, idx]
    return(g' * invsym(Vi) * g)
}
end

* zs_design <xv> <zterms> <touse>: the count design (X, constant last; xv
* its variables, built by the caller)
* and the candidate design (Z, constant first, collinear columns dropped by
* _rmcoll) as Mata matrices ZS_X and ZS_Z; r(znames), the candidate columns'
* canonical names in Z's order (after _cons); r(zidx_<k>), the Z positions of
* the k-th term's columns; r(nterms)
capture program drop zs_design
program define zs_design, rclass
    args xv zterms touse
    local zn ""
    local zv ""
    local k 0
    foreach t of local zterms {
        local ++k
        fvexpand `t' if `touse'
        local names "`r(varlist)'"
        foreach nm of local names {
            tcanon `nm'
            if "`r(kind)'" != "ok" continue
            local cn "`r(name)'"
            * the column from its canonical name: a level l.v is (v == l), a
            * covariate c.v or v is v, a product their product
            local ex ""
            local parts = subinstr("`cn'", "#", " ", .)
            foreach p of local parts {
                if ustrregexm("`p'", "^([0-9]+)\.(.+)$") local f = "(" + ustrregexs(2) + " == " + ustrregexs(1) + ")"
                else local f = cond(substr("`p'", 1, 2) == "c.", substr("`p'", 3, .), "`p'")
                local ex = cond("`ex'" == "", "`f'", "`ex' * `f'")
            }
            tempvar v
            quietly generate double `v' = `ex' if `touse'
            local zn "`zn' `cn'"
            local zv "`zv' `v'"
            local term_`k' "`term_`k'' `cn'"
        }
    }
    * collinear candidates (with the constant): each column in turn joins the
    * columns kept so far unless it adds no rank, so a later column goes
    * before an earlier one, as the module's collinear_columns() (and lm())
    * drop it; _rmcoll on the whole list kept the later column of Stage A's
    * z1 and zcol = 2 z1 + 1 and dropped z1
    local kept ""
    foreach v of local zv {
        local nk : word count `kept'
        quietly _rmcoll `kept' `v' if `touse', forcedrop
        local nr : word count `r(varlist)'
        if `nr' == `nk' + 1 local kept "`kept' `v'"
    }
    local zn2 ""
    local zv2 ""
    local j 0
    foreach v of local zv {
        local ++j
        local nm : word `j' of `zn'
        local in : list v in kept
        if `in' {
            local zn2 "`zn2' `nm'"
            local zv2 "`zv2' `v'"
        }
        else display as text "candidate `nm' dropped as collinear"
    }
    tempvar one
    quietly generate double `one' = 1
    mata: ZS_X = st_data(., tokens("`xv' `one'"), "`touse'")
    mata: ZS_Zm = st_data(., tokens("`one' `zv2'"), "`touse'")
    return local znames = trim("`zn2'")
    forvalues t = 1/`k' {
        local idx ""
        foreach nm of local term_`t' {
            local pos : list posof "`nm'" in zn2
            if `pos' > 0 local idx "`idx' `=`pos' + 1'"
        }
        return local zidx_`t' = trim("`idx'")
    }
    return local nterms `k'
end

* zs_post <block> <znames> <zterms> <k> [joint]: the rows of the test just
* computed (ZS_*), block zs: all, _cons, each column, each term of two or more
* columns; with joint "" only all and _cons (zs_nb2, zs_nb1)
capture program drop zs_post
program define zs_post
    args block znames zterms nterms full zidx
    local q = colsof(ZS_U)
    tempname p
    scalar `p' = chi2tail(`q', scalar(ZS_LM))
    tp `block' "" all "" stat scalar(ZS_LM)
    tp `block' "" all "" df `q'
    tp `block' "" all "" p `p'
    scalar `p' = 2 * normal(-abs(scalar(ZS_ZINT)))
    tp `block' "" _cons "" z scalar(ZS_ZINT)
    tp `block' "" _cons "" p `p'
    if "`full'" == "" exit
    local j 1
    foreach nm of local znames {
        local ++j
        scalar `p' = 2 * normal(-abs(ZS_Z[1,`j']))
        tp `block' "" "`nm'" "" z ZS_Z[1,`j']
        tp `block' "" "`nm'" "" p `p'
    }
    forvalues t = 1/`nterms' {
        local idx : word `t' of `zidx'
        local idx = subinstr("`idx'", "_", " ", .)
        local nidx : word count `idx'
        if `nidx' < 2 continue
        local tn : word `t' of `zterms'
        mata: st_numscalar("ZS_W", zs_joint(strtoreal(tokens("`idx'"))))
        scalar `p' = chi2tail(`nidx', scalar(ZS_W))
        tp `block' "" "`tn'" "" stat scalar(ZS_W)
        tp `block' "" "`tn'" "" df `nidx'
        tp `block' "" "`tn'" "" p `p'
    }
    tp zsg "" "" "" n0 scalar(ZS_N0)
    tp zsg "" "" "" E0 scalar(ZS_E0)
    tp zsg "" "" "" hmax scalar(ZS_HMAX)
    tp zsg "" "" "" neff scalar(ZS_NEFF)
end

* zs_eval <disp>: zs_test at the current nbreg or cntml estimates (e(b): the
* count columns of ZS_X's order, then ln alpha or ln delta), with the offset
* variable $ZS_OFF and the outcome $ZS_Y over $ZS_TOUSE
capture program drop zs_eval
program define zs_eval
    args disp
    tempname B
    matrix `B' = e(b)
    local k = colsof(`B')
    mata: ZS_b = st_matrix("`B'")[1, 1::(`k' - 1)]'; ZS_th = st_matrix("`B'")[1, `k']
    mata: zs_test(st_data(., "$ZS_Y", "$ZS_TOUSE"), ZS_X, ZS_Zm, st_data(., "$ZS_OFF", "$ZS_TOUSE"), ZS_b, ZS_th, "`disp'")
end

* zs_case <spec> <y> <xterms> <expo> <zterms> <zbok>: one case
capture program drop zs_case
program define zs_case
    args spec y xterms expo zterms zbok
    global T_SPEC `spec'
    display as text _n "================ `spec'"
    tempvar touse lnoff
    local zvars ""
    foreach t of local zterms {
        local parts = subinstr("`t'", "#", " ", .)
        foreach p of local parts {
            local u "`p'"
            if substr("`u'", 1, 2) == "i." | substr("`u'", 1, 2) == "c." local u = substr("`u'", 3, .)
            local zvars "`zvars' `u'"
        }
    }
    local xvars ""
    foreach t of local xterms {
        local u "`t'"
        if substr("`u'", 1, 2) == "i." local u = substr("`u'", 3, .)
        local xvars "`xvars' `u'"
    }
    mark `touse'
    markout `touse' `y' `xvars' `expo' `zvars'
    quietly generate double `lnoff' = ln(`expo') if `touse'
    global ZS_Y `y'
    global ZS_OFF `lnoff'
    global ZS_TOUSE `touse'
    * the count design's variables, here so that they live for the whole
    * case (a program's temporary variables end with it)
    fvrevar `xterms' if `touse'
    local xv "`r(varlist)'"
    quietly _rmcoll `xv' if `touse', forcedrop
    local xv "`r(varlist)'"
    zs_design "`xv'" "`zterms'" `touse'
    local znames "`r(znames)'"
    local nterms = r(nterms)
    local zidx ""
    forvalues t = 1/`nterms' {
        local zi = subinstr("`r(zidx_`t')'", " ", "_", .)
        if "`zi'" == "" local zi "-"
        local zidx "`zidx' `zi'"
    }
    * NB2: nbreg, then cntml's polish from its estimates
    quietly nbreg `y' `xv' if `touse', exposure(`expo') $T97_TOL iterate(1000)
    assert e(converged) == 1
    tempname b0
    matrix `b0' = e(b)
    cntml `y' `xv' if `touse', model(nb2) exposure(`expo') tolopts($T97_TOL) from(`b0')
    assert e(converged) == 1
    local ll2 = e(ll)
    estimates store ZS_NB2
    * NB1
    quietly nbreg `y' `xv' if `touse', exposure(`expo') dispersion(constant) $T97_TOL iterate(1000)
    local nb1ok = (e(converged) == 1)
    local ll1 = e(ll)
    if `nb1ok' {
        estimates store ZS_NB1
        tempname B1
        matrix `B1' = e(b)
        local k = colsof(`B1')
        quietly predict double ZS_MU1 if `touse', n
        quietly generate double ZS_LF0 = -(ZS_MU1 / exp(`B1'[1, `k'])) * ln1p(exp(`B1'[1, `k'])) if `touse'
        quietly summarize ZS_LF0 if `touse', meanonly
        if r(min) < -709 local nb1ok 0
        drop ZS_MU1 ZS_LF0
    }
    local chosen = cond(`nb1ok' & `ll1' > `ll2', 2, 1)
    quietly count if `touse'
    tp fit "" "" "" N r(N)
    tp fit "" "" "" ll_nb2 `ll2'
    if !missing(`ll1') tp fit "" "" "" ll_nb1 `ll1'
    tp fit "" "" "" nb1_ok `nb1ok'
    tp fit "" "" "" chosen `chosen'
    * each baseline's LM and z(_cons); the chosen one's full table
    estimates restore ZS_NB2
    zs_eval mean
    zs_post zs_nb2 "`znames'" "`zterms'" `nterms' "" "`zidx'"
    if `chosen' == 1 zs_post zs "`znames'" "`zterms'" `nterms' full "`zidx'"
    if `nb1ok' {
        estimates restore ZS_NB1
        zs_eval constant
        zs_post zs_nb1 "`znames'" "`zterms'" `nterms' "" "`zidx'"
        if `chosen' == 2 zs_post zs "`znames'" "`zterms'" `nterms' full "`zidx'"
    }
    * zinbscore (reported) and S0's exact check
    if "`zbok'" == "1" {
        local inf = cond("`zterms'" == "", "_cons", "`zterms'")
        capture noisily zinbscore `y' `xterms' if `touse', inflate(`inf') exposure(`expo')
        if _rc == 0 {
            tp x_zb "" lm "" value r(lm)
            tp x_zb "" z_int "" value r(z_int)
            foreach dd in mean constant {
                if !missing(r(lm_`dd')) {
                    tp x_zb "" lm_`dd' "" value r(lm_`dd')
                    tp x_zb "" z_int_`dd' "" value r(z_int_`dd')
                    tp x_zb "" ll_`dd' "" value r(ll_`dd')
                    local zb_lm_`dd' = r(lm_`dd')
                    local zb_zi_`dd' = r(z_int_`dd')
                }
            }
            local zbch = cond("`r(dispersion)'" == "mean", 1, 2)
            tp x_zb "" chosen "" value `zbch'
            foreach dd in mean constant {
                if "`zb_lm_`dd''" == "" continue
                quietly nbreg `y' `xv' if `touse', offset(`lnoff') dispersion(`dd') iterate(300)
                zs_eval `dd'
                tp x_exact "" lm_`dd' "" mine scalar(ZS_LM)
                tp x_exact "" lm_`dd' "" zinbscore `zb_lm_`dd''
                tp x_exact "" z_int_`dd' "" mine scalar(ZS_ZINT)
                tp x_exact "" z_int_`dd' "" zinbscore `zb_zi_`dd''
            }
        }
        else tp x_zb "" "" "" rc _rc
    }
    capture estimates drop ZS_NB2 ZS_NB1
end

* the bundled sim_count (S0-i)
use "validation/data/sim_count.dta", clear
zs_case readme late_payments_zi "x1 x2 i.f1" months_observed "x1 x2 i.f1 w" 1
zs_case lp late_payments "x1 x2 i.f1" months_observed "x1 x2 i.f1 w" 1

* script 97a's data
use "$T_DATADIR/sim_zi_score.dta", clear
quietly generate double lnzpos = ln(zpos)
zs_case nb2 y_nb2 "x1 x2 i.f" months "z1 z2 zb i.zf" 1
zs_case nb1 y_nb1 "x1 x2 i.f" months "z1 z2 zb i.zf" 1
zs_case few y_few "x1 x2 i.f" months "z1 z2 zb i.zf" 1
zs_case none y_nb2 "x1 x2 i.f" months "" 1
zs_case terms y_nb2 "x1 x2 i.f" months "z1 z2 c.z1#c.z2 c.z1#c.z1 i.zf i.zf#c.z2 lnzpos" 0
zs_case miss y_nb2 "x1 x2 i.f" months "zmiss z2" 1
zs_case col y_nb2 "x1 x2 i.f" months "z1 zcol z2" 0
zs_case deg y_nb2 "x1 x2 i.f" months "z1 i.zdeg" 1
zs_case big y_big "x1 x2 i.f" months_big "z1 z2" 1
zs_case zinb y_zinb "x1 x2 i.f" months "z1 z2 zb i.zf" 1

tsave "`refdir'/stata_zi_score.dta"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ref
