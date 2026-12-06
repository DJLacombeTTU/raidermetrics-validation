* diag_stata_mata.do
*
* The plot grids and elasticities of 1.2.0 (DIAGNOSTICS_SPEC.md, Sections 5
* and 6) computed in Mata from each model's analytic derivatives at the
* estimates, for do-files 92 and 93. Stata's margins command takes dydx(),
* eyex(), dyex() and eydx() by numerical derivatives, about 1e-8 off in
* absolute terms, which fails CONVENTIONS 7's rule on small effects (1.1.0's
* X1-F and its precedent in 82; INTERACTIONS_SPEC.md, Section 9.5), so the
* references come from here and margins' own results are posted as x_<block>
* cross-checks. Each do-file reads it with -include- after
* terms_stata_lib.do, terms_stata_mata.do (the design: tmata_load, tmata_X,
* tmata_D, tmata_x, tmata_ov, and the Tobit family's lim_stat) and
* terms_stata_mi.do (tmi_stat: the multinomial probit, the zero-inflated
* models and the generalized ordered model), whose code it calls unchanged.
* Not a pipeline step, so not numbered.
*
* The model (DGmodel): q indices H (n x q), the columns of equation e of the
* identified coefficients b (TMeq gives each column's equation) times the
* design, plus ancillary parameters; per row a statistic m(H) with its
* gradient G (n x q) and Hessian GG (n x q^2, element (e, f) in column
* (e - 1) q + f) in the indices:
*   lin    m = H                                      (Linear, Panel)
*   bern   m = F(H), F logistic or normal             (Binary, Fractional)
*   cnt    m = exp(H + ln exposure)                   (Poisson, NB2)
*   zi     tmi_stat's: (1 - F(H2)) exp(H1 + ln exposure)
*   gen    tmi_stat's: outcome j of the generalized ordered model
*   mnp    tmi_stat's: outcome j of the multinomial probit
*   mnl    outcome j of the multinomial logit, P_j = exp(E_j) / sum exp(E_k),
*          E = (0, H): G_k = P_j (1(j = k + 1) - P_(k+1)) and
*          GG_kl = P_j (d_j(l) - P_l')(d_j(k) - P_k') - P_j P_k' (1(k = l) - P_l')
*   po     the proportional-odds model, ologit's and oprobit's: indices
*          H_e = x'b - cut_e, e = 1 .. E, and gen's statistic; parameters (b,
*          cut_1 .. cut_E), dm/dcut_e = -dm/dH_e
*   lim    the Tobit family's statistics (lim_stat: xb, pr, e, ystar between
*          the limits a and b), one index mu = x'b and ancillary ln sigma
* At the means (one row) the exposure is the weighted mean exposure
* (COUNT_SPEC CD10), as terms_stata_mi.do's tmi_index.
* Per row, in a state (the data or the means, with overrides): m, its
* Jacobian Jm (n x p) in the parameters, and for a base covariate v the
* slope s = sum_e G_e d_e, d_e = D_v b_e (every column containing v, by the
* product rule and the transformation's derivative), with its Jacobian
* Js = (sum_e GG_eg d_e) X_c + G_g D_v,c for a column c of equation g.
* Items, averaged over the rows with the weights (one row at the means:
* weight 1):
*   pr|-|mode|ov           the prediction (the margins plot's point)
*   cov|v|mode|ov          the marginal effect of covariate v (the effect plot)
*   dc|f=l=r|mode|ov       the discrete change of factor f from level r to l
*   el|v=kind|mode|ov      an elasticity of v: eyex = x s / m, dyex = x s,
*                          eydx = s / m, x the state's value of v on its own
*                          scale (Section 6.1); J by the quotient rule
* V = J V_theta J'. Only estimates and SEs are posted (the statistic follows
* from them).
*
* dgm_setup <model> <link> <wvar> <offvar> <vars> <tvmap>   after a fit (and
*     limml's polish for the Tobit family)
* dgm_block <block> <eq> <stat> <a> <b> <items> <names>   items separated by
*     ";", names "term|col" in order; posts b and se

mata:
// the indices of a design, with the exposure (cnt, zi: the first index)
real matrix dgm_index(real matrix X, real colvector beta, real scalar mode, real scalar withoff)
{
    external real rowvector TMeq
    external real colvector TMoff
    external real scalar TMoffm
    external string scalar DGmodel
    real scalar q, e
    real matrix H
    real rowvector sel
    q = max(TMeq)
    H = J(rows(X), q, 0)
    for (e = 1; e <= q; e++) {
        sel = selectindex(TMeq :== e)
        H[., e] = X[., sel] * beta[sel]
    }
    if (withoff & (DGmodel == "cnt" | DGmodel == "zi")) {
        if (mode == 1) H[., 1] = H[., 1] :+ TMoffm
        else H[., 1] = H[., 1] + TMoff
    }
    return(H)
}

// m, G, GG of the single-index and multinomial-logit models; the others by
// tmi_stat (zi, gen, mnp)
void dgm_stat(string scalar stat, real matrix H, real colvector m, real matrix G, real matrix GG)
{
    external string scalar DGmodel, TMmodel
    real scalar n, q, j, k, l, kk, ll
    real colvector F, f
    real matrix E, P
    n = rows(H)
    q = cols(H)
    if (DGmodel == "lin") {
        m = H[., 1]; G = J(n, 1, 1); GG = J(n, 1, 0)
        return
    }
    if (DGmodel == "bern") {
        m = tmi_F(H[., 1]); G = tmi_f(H[., 1]); GG = tmi_fp(H[., 1])
        return
    }
    if (DGmodel == "cnt") {
        m = exp(H[., 1]); G = m; GG = m
        return
    }
    if (DGmodel == "mnl") {
        j = strtoreal(stat)
        E = (J(n, 1, 0), H)
        E = exp(E :- rowmax(E))
        P = E :/ rowsum(E)
        m = P[., j]
        G = J(n, q, 0)
        GG = J(n, q * q, 0)
        for (k = 1; k <= q; k++) {
            kk = k + 1
            G[., k] = m :* ((j == kk) :- P[., kk])
            for (l = 1; l <= q; l++) {
                ll = l + 1
                GG[., (k - 1) * q + l] = m :* ((j == ll) :- P[., ll]) :* ((j == kk) :- P[., kk]) - m :* P[., kk] :* ((k == l) :- P[., ll])
            }
        }
        return
    }
    // zi, gen, mnp, po (gen's statistic on the po indices)
    TMmodel = (DGmodel == "po" ? "gen" : DGmodel)
    tmi_stat(stat, H, m, G, GG)
}

// per row in a state: m, Jm; and with v != "", s and Js
void dgm_rows(string scalar stat, real scalar a, real scalar bb, real scalar mode, string rowvector ovn, real rowvector ovv,
              string scalar v, real colvector m, real matrix Jm, real colvector s, real matrix Js)
{
    external string scalar DGmodel
    external real rowvector TMeq
    external real scalar DGk, DGE
    real matrix b, X, Dv, H, Dd, G, GG, A, GGs
    real colvector beta, cut, mmu, ms, mmumu, mmus, d, sg
    real scalar n, q, e, g, sig
    b = st_matrix("TMB")
    X = tmata_X(mode, ovn, ovv)
    n = rows(X)
    if (v != "") Dv = tmata_D(mode, ovn, ovv, v)
    if (DGmodel == "lim") {
        beta = b[1, 1..DGk]'
        sig = exp(b[1, DGk + 1])
        lim_stat(stat, X * beta, sig, a, bb, m, mmu, ms, mmumu, mmus)
        Jm = (mmu :* X, ms)
        if (v != "") {
            d = Dv * beta
            s = mmu :* d
            Js = (mmumu :* d :* X + mmu :* Dv, mmus :* d)
        }
        return
    }
    if (DGmodel == "po") {
        beta = b[1, 1..DGk]'
        cut = b[1, DGk + 1..DGk + DGE]
        H = J(n, DGE, 1) :* (X * beta) :- cut
        dgm_stat(stat, H, m, G, GG)
        sg = rowsum(G)
        Jm = (sg :* X, -G)
        if (v != "") {
            d = Dv * beta
            s = sg :* d
            GGs = J(n, DGE, 0)
            for (g = 1; g <= DGE; g++) {
                for (e = 1; e <= DGE; e++) GGs[., g] = GGs[., g] + GG[., (e - 1) * DGE + g]
            }
            Js = (rowsum(GGs) :* d :* X + sg :* Dv, -GGs :* d)
        }
        return
    }
    beta = b'
    q = max(TMeq)
    H = dgm_index(X, beta, mode, 1)
    dgm_stat(stat, H, m, G, GG)
    Jm = G[., TMeq] :* X
    if (v != "") {
        Dd = dgm_index(Dv, beta, mode, 0)
        s = rowsum(G :* Dd)
        A = J(n, q, 0)
        for (g = 1; g <= q; g++) {
            for (e = 1; e <= q; e++) A[., g] = A[., g] + GG[., (e - 1) * q + g] :* Dd[., e]
        }
        Js = A[., TMeq] :* X + G[., TMeq] :* Dv
    }
}

// one item: its estimate and Jacobian row
void dgm_item(string scalar item, string scalar stat, real scalar a, real scalar bb, real scalar est, real rowvector jr)
{
    external real colvector TMw
    string rowvector f, fv, ovn, ov2
    real rowvector ovv, ov2v
    real scalar mode, W
    real colvector w, m, s, m0, s0, x, val
    real matrix Jm, Js, Jm0, Js0, Jv
    string scalar base, fn, kind
    f = tokens(subinstr(item, "|", " "))
    mode = (f[3] == "means")
    tmata_ov(f[4], ovn, ovv)
    w = (mode == 1 ? 1 : TMw)
    W = sum(w)
    if (f[1] == "pr") {
        dgm_rows(stat, a, bb, mode, ovn, ovv, "", m, Jm, s, Js)
        est = sum(w :* m) / W
        jr = colsum(w :* Jm) / W
        return
    }
    if (f[1] == "cov") {
        dgm_rows(stat, a, bb, mode, ovn, ovv, f[2], m, Jm, s, Js)
        est = sum(w :* s) / W
        jr = colsum(w :* Js) / W
        return
    }
    if (f[1] == "el") {
        fv = tokens(subinstr(f[2], "=", " "))
        kind = fv[2]
        dgm_rows(stat, a, bb, mode, ovn, ovv, fv[1], m, Jm, s, Js)
        tmata_base(fv[1], base, fn)
        x = tmata_x(base, mode, ovn, ovv)
        if (kind == "eyex") {
            val = x :* s :/ m
            Jv = x :* (Js :/ m - (s :/ m:^2) :* Jm)
        }
        else if (kind == "dyex") {
            val = x :* s
            Jv = x :* Js
        }
        else {
            val = s :/ m
            Jv = Js :/ m - (s :/ m:^2) :* Jm
        }
        est = sum(w :* val) / W
        jr = colsum(w :* Jv) / W
        return
    }
    // dc|f=l=r
    fv = tokens(subinstr(f[2], "=", " "))
    ov2 = (ovn, fv[1])
    ov2v = (ovv, strtoreal(fv[2]))
    dgm_rows(stat, a, bb, mode, ov2, ov2v, "", m, Jm, s, Js)
    ov2v[cols(ov2v)] = strtoreal(fv[3])
    dgm_rows(stat, a, bb, mode, ov2, ov2v, "", m0, Jm0, s0, Js0)
    est = sum(w :* (m - m0)) / W
    jr = colsum(w :* (Jm - Jm0)) / W
}

void dgm_block(string scalar stat, real scalar a, real scalar bb, string scalar items)
{
    real matrix V, JM
    real rowvector E, jr
    real scalar i, est
    string rowvector it
    V = st_matrix("TMV")
    it = tokens(items, ";")
    E = J(1, 0, .)
    JM = J(0, cols(V), .)
    for (i = 1; i <= cols(it); i++) {
        if (it[i] == ";") continue
        dgm_item(it[i], stat, a, bb, est, jr)
        E = (E, est)
        JM = (JM \ jr)
    }
    st_matrix("DGE_", E)
    st_matrix("DGS_", sqrt(diagonal(JM * V * JM'))')
}
end

* dgm_setup <model> <link> <wvar> <offvar> <vars> <tvmap>: after a fit, the
* identified columns of the coefficients (tcanon), numbered by equation; the
* ancillary parameters kept for po (the cutpoints) and lim (ln sigma) and
* dropped otherwise (NB2's and ZINB's ln alpha, which no statistic reads);
* b and V restricted to them (TMB, TMV); the data of the base variables
capture program drop dgm_setup
program define dgm_setup
    args model link wvar offvar vars tvmap
    local bn : colnames e(b)
    local bq : coleq e(b)
    local cols ""
    local eqs ""
    local idx ""
    local anc ""
    local eqlist ""
    local j = 0
    foreach b of local bn {
        local ++j
        local q : word `j' of `bq'
        local isanc = inlist("`q'", "/", "lnsigma", "lnalpha") | inlist("`b'", "lnsigma", "lnalpha") | ustrregexm("`b'", "^cut[0-9]+$")
        if `isanc' {
            if "`model'" == "po" & ustrregexm("`b'", "^cut[0-9]+$") local anc "`anc' `j'"
            if "`model'" == "lim" & inlist("lnsigma", "`q'", "`b'") local anc "`anc' `j'"
            continue
        }
        tcanon `b'
        if "`r(kind)'" != "ok" continue
        local cols "`cols' `r(name)'"
        local en : list posof "`q'" in eqlist
        if `en' == 0 {
            local eqlist "`eqlist' `q'"
            local en : list posof "`q'" in eqlist
        }
        local eqs "`eqs' `en'"
        local idx "`idx' `j'"
    }
    local k : word count `cols'
    local na : word count `anc'
    if "`model'" == "lim" assert `na' == 1
    local idx "`idx' `anc'"
    mata: st_matrix("TMB", st_matrix("e(b)")[1, strtoreal(tokens("`idx'"))])
    mata: st_matrix("TMV", st_matrix("e(V)")[strtoreal(tokens("`idx'")), strtoreal(tokens("`idx'"))])
    tempvar touse
    quietly generate byte `touse' = e(sample)
    mata: DGmodel = "`model'"
    mata: TMlink = "`link'"
    mata: DGk = `k'
    mata: DGE = `na'
    mata: tmi_load("`cols'", "`eqs'", "`vars'", "`touse'", "`wvar'", "`offvar'", "`tvmap'")
    global DG_COLS "`cols'"
end

* dgm_block <block> <eq> <stat> <a> <b> <items> <names>
capture program drop dgm_block
program define dgm_block
    args block eq stat a b items names
    mata: dgm_block("`stat'", `a', `b', "`items'")
    local k = colsof(DGE_)
    local nn : word count `names'
    assert `k' == `nn'
    forvalues i = 1/`k' {
        local ni : word `i' of `names'
        gettoken ti ci : ni, parse("|")
        local ci = substr("`ci'", 2, .)
        tp `block' "`eq'" "`ti'" "`ci'" b DGE_[1,`i']
        tp `block' "`eq'" "`ti'" "`ci'" se DGS_[1,`i']
    }
end
