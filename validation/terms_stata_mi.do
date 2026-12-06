* terms_stata_mi.do
*
* The margins of the multi-index models with terms, computed in Mata from
* their analytic derivatives at the estimates, for do-files 77 (the
* generalized ordered logit and probit), 78 (the multinomial probit), 81
* (ZIP and ZINB) and 85: Stata's
* margins command takes each dydx() by a numerical derivative, about 1e-8
* off in absolute terms, which fails CONVENTIONS 7's rule on small effects
* and on p-values far in the tail (X1 Stage A; the owner's decision 1 of
* 2026-11-15, following 82's precedent: INTERACTIONS_SPEC.md, Section 9.5).
* The reference is this engine's; the do-files post margins' own results
* under x_<block> as a cross-check. Each do-file reads it with -include-
* after terms_stata_lib.do and terms_stata_mata.do, whose design functions
* (tmata_load, tmata_X, tmata_D, tmata_ov, tmata_post) it uses. Not a
* pipeline step, so not numbered.
*
* The model: q indices, eta_e = X_e b_e (the columns of equation e of
* e(b), named as Stata names them, each a product of its components as in
* terms_stata_mata.do), plus an offset in the first for ZI; a statistic m(eta)
* with its gradient G (n x q) and Hessian GG (n x q^2, element (e, f) in
* column (e - 1) q + f):
*   zi    eta_1 = x'b + ln(exposure), eta_2 = z'g (the inflation equation,
*         logit): m = (1 - F(eta_2)) exp(eta_1), Stata's predict(n). At the
*         means the exposure is the weighted mean exposure (COUNT_SPEC CD10,
*         as 81b)
*   gen   eta_e = x'b_e + c_e, e = 1 .. E, P(y > e) = F(eta_e) (logit or
*         probit): outcome j's probability F(eta_{j-1}) - F(eta_j), with
*         F(eta_0) = 1 and F(eta_{E+1}) = 0, ordgen's predict(pr outcome(j))
*   mnp   eta_k = x'b_k, k = 2 .. J (eta_1 = 0, the base), one index per
*         non-base equation: outcome j's probability P_j = int phi(z)
*         prod_{k != j} Phi(z + D_k) dz, D_k = eta_j - eta_k (mprobit's
*         normalization), its derivatives in the D's likewise, by the
*         composite 20-point Gauss-Legendre rule of terms_r_lib.R's
*         tm_gl_rule (unit panels on [-14, 14 + max(0, -min D)]), then in
*         the eta's by dD_k/d eta_l = 1(l = j) - 1(l = k); mprobit's
*         predict(outcome(#j)) (78 fits it at intpoints(100))
* The margins of Sections 3.2 to 3.5 with their analytic Jacobians in b:
*   cov  the average of sum_e G_e d_e, d_e = D_{v,e} b_e; J for a column c
*        of equation f: mean((sum_e GG_ef d_e) X_c + G_f D_{v,c})
*   dc   the average of m(X1) - m(X0); J = mean(G_f(X1) X1_c - G_f(X0) X0_c)
*   pm   the average of m(X1); J = mean(G_f(X1) X1_c)
* in a state, weighted (one row at the means: weight 1); V = J V_b J'.
* Differences (Section 3.7) by a contrast of the items, as terms_stata_mata.do.
*
* tmi_setup <model> <link> <wvar> <offvar>   after a fit: the identified
*     columns of every equation of e(b) but ancillary ones (eq "/"), b and V
*     restricted to them (matrices TMB, TMV), the data
* tmi_block <block> <eq> <stat> <items> <names> [contrast]
* tmi_main <eq> <stat> <wsum>, tmi_edge <case> <eq> <stat> <wsum>: the
*     blocks tmain_margins and tedge_margins post, as terms_stata_mata.do's
*     tmata_main and 82's edgemata

mata:
real colvector tmi_F(real colvector z)
{
    external string scalar TMlink
    return(TMlink == "logit" ? invlogit(z) : normal(z))
}
real colvector tmi_f(real colvector z)
{
    external string scalar TMlink
    real colvector F
    if (TMlink == "logit") {
        F = invlogit(z)
        return(F :* (1 :- F))
    }
    return(normalden(z))
}
real colvector tmi_fp(real colvector z)
{
    external string scalar TMlink
    real colvector F
    if (TMlink == "logit") {
        F = invlogit(z)
        return(F :* (1 :- F) :* (1 :- 2 :* F))
    }
    return(-z :* normalden(z))
}

void tmi_load(string scalar cols, string scalar eqs, string scalar vars, string scalar touse, string scalar wvar,
              string scalar offvar, string scalar tvmap)
{
    external real rowvector TMeq
    external real colvector TMoff, TMw
    external real scalar TMoffm
    tmata_load(cols, vars, touse, wvar, tvmap)
    TMeq = strtoreal(tokens(eqs))
    if (offvar == "") {
        TMoff = J(rows(TMw), 1, 0)
        TMoffm = 0
    }
    else {
        TMoff = ln(st_data(., offvar, touse))
        TMoffm = ln(sum(TMw :* exp(TMoff)) / sum(TMw))
    }
}

// the indices (n x q) of a design X; mode 1 the means
real matrix tmi_index(real matrix X, real colvector beta, real scalar mode, real scalar withoff)
{
    external real rowvector TMeq
    external real colvector TMoff
    external real scalar TMoffm
    external string scalar TMmodel
    real scalar q, e
    real matrix H
    real rowvector sel
    q = max(TMeq)
    H = J(rows(X), q, 0)
    for (e = 1; e <= q; e++) {
        sel = selectindex(TMeq :== e)
        H[., e] = X[., sel] * beta[sel]
    }
    if (withoff & TMmodel == "zi") {
        if (mode == 1) H[., 1] = H[., 1] :+ TMoffm
        else H[., 1] = H[., 1] + TMoff
    }
    return(H)
}

// the multinomial probit's quadrature rule for the differences D (n x na)
void tmi_gl(real matrix D, real rowvector z, real rowvector wz)
{
    real scalar K, i, hi, a
    real matrix Jm, V
    real rowvector L, t, wt
    K = 20
    Jm = J(K, K, 0)
    for (i = 1; i < K; i++) {
        Jm[i, i + 1] = i / sqrt(4 * i^2 - 1)
        Jm[i + 1, i] = Jm[i, i + 1]
    }
    V = .
    L = .
    symeigensystem(Jm, V, L)
    t = L
    wt = 2 :* (V[1, .]:^2)
    hi = 14 + ceil(max((0, -min(D))))
    z = J(1, 0, .)
    wz = J(1, 0, .)
    for (a = -14; a < hi; a++) {
        z = (z, a :+ (t :+ 1) :/ 2)
        wz = (wz, wt :/ 2)
    }
}

// W times the Phi's of every difference but ex1 and ex2 (0: none)
real matrix tmi_mnp_oth(real matrix W, pointer(real matrix) rowvector Fp, real scalar ex1, real scalar ex2)
{
    real matrix o
    real scalar l
    o = W
    for (l = 1; l <= cols(Fp); l++) {
        if (l != ex1 & l != ex2) {
            o = o :* (*Fp[l])
        }
    }
    return(o)
}

// outcome j of the multinomial probit: m, G (n x q), GG (n x q^2)
void tmi_mnp(real scalar j, real matrix H, real colvector m, real matrix G, real matrix GG)
{
    real scalar n, q, Jo, na, a, b, k, l
    real matrix E, D, Z, W, C, g, A
    real rowvector oth, z, wz
    pointer(real matrix) rowvector Fp, fp
    pointer(real colvector) matrix Hd
    n = rows(H)
    q = cols(H)
    Jo = q + 1
    E = (J(n, 1, 0), H)
    oth = select(1..Jo, (1..Jo) :!= j)
    na = cols(oth)
    D = E[., j] :- E[., oth]
    tmi_gl(D, z, wz)
    Z = J(n, 1, z)
    W = J(n, 1, wz :* normalden(z))
    Fp = J(1, na, NULL)
    fp = J(1, na, NULL)
    for (a = 1; a <= na; a++) {
        Fp[a] = &(normal(Z :+ D[., a]))
        fp[a] = &(normalden(Z :+ D[., a]))
    }
    m = rowsum(tmi_mnp_oth(W, Fp, 0, 0))
    g = J(n, na, 0)
    Hd = J(na, na, NULL)
    for (a = 1; a <= na; a++) {
        A = tmi_mnp_oth(W, Fp, a, 0)
        g[., a] = rowsum(A :* (*fp[a]))
        Hd[a, a] = &(rowsum(A :* (-(Z :+ D[., a])) :* (*fp[a])))
        for (b = a + 1; b <= na; b++) {
            Hd[a, b] = &(rowsum(tmi_mnp_oth(W, Fp, a, b) :* (*fp[a]) :* (*fp[b])))
            Hd[b, a] = Hd[a, b]
        }
    }
    C = J(na, q, 0)
    for (a = 1; a <= na; a++) {
        for (k = 2; k <= Jo; k++) {
            C[a, k - 1] = (k == j) - (oth[a] == k)
        }
    }
    G = g * C
    GG = J(n, q * q, 0)
    for (k = 1; k <= q; k++) {
        for (l = 1; l <= q; l++) {
            for (a = 1; a <= na; a++) {
                for (b = 1; b <= na; b++) {
                    if (C[a, k] != 0 & C[b, l] != 0) {
                        GG[., (k - 1) * q + l] = GG[., (k - 1) * q + l] + (*Hd[a, b]) :* (C[a, k] * C[b, l])
                    }
                }
            }
        }
    }
}

void tmi_stat(string scalar stat, real matrix H, real colvector m, real matrix G, real matrix GG)
{
    external string scalar TMmodel
    real scalar n, q, j
    real colvector mu, F, f, fp
    n = rows(H)
    q = cols(H)
    G = J(n, q, 0)
    GG = J(n, q * q, 0)
    if (TMmodel == "mnp") {
        tmi_mnp(strtoreal(stat), H, m, G, GG)
        return
    }
    if (TMmodel == "zi") {
        mu = exp(H[., 1])
        F = invlogit(H[., 2])
        f = F :* (1 :- F)
        fp = f :* (1 :- 2 :* F)
        m = (1 :- F) :* mu
        G[., 1] = m
        G[., 2] = -f :* mu
        GG[., 1] = m
        GG[., 2] = -f :* mu
        GG[., 3] = -f :* mu
        GG[., 4] = -fp :* mu
        return
    }
    // gen: outcome j
    j = strtoreal(stat)
    m = J(n, 1, 0)
    if (j <= q) {
        m = m - tmi_F(H[., j])
        G[., j] = -tmi_f(H[., j])
        GG[., (j - 1) * q + j] = -tmi_fp(H[., j])
    }
    if (j >= 2) {
        m = m + tmi_F(H[., j - 1])
        G[., j - 1] = tmi_f(H[., j - 1])
        GG[., (j - 2) * q + j - 1] = tmi_fp(H[., j - 1])
    }
    else m = m :+ 1
}

// one item: "type|focal|mode|overrides"; est (scalar) and its Jacobian row
void tmi_item(string scalar item, string scalar stat, real colvector beta, real scalar est, real rowvector jr)
{
    external real colvector TMw
    external real rowvector TMeq
    string rowvector f, fv, ovn, ov2
    real rowvector ovv, ov2v, sel
    real scalar mode, L, R, q, e, g, n
    real colvector w, m, m0
    real matrix X, Dv, X1, X0, H, Dd, G, GG, G0, GG0, A
    f = tokens(subinstr(item, "|", " "))
    mode = (f[3] == "means")
    tmata_ov(f[4], ovn, ovv)
    w = (mode == 1 ? 1 : TMw)
    q = max(TMeq)
    if (f[1] == "cov") {
        X = tmata_X(mode, ovn, ovv)
        Dv = tmata_D(mode, ovn, ovv, f[2])
        n = rows(X)
        H = tmi_index(X, beta, mode, 1)
        Dd = tmi_index(Dv, beta, mode, 0)
        tmi_stat(stat, H, m, G, GG)
        A = J(n, q, 0)
        for (g = 1; g <= q; g++) {
            for (e = 1; e <= q; e++) A[., g] = A[., g] + GG[., (e - 1) * q + g] :* Dd[., e]
        }
        est = sum(w :* rowsum(G :* Dd)) / sum(w)
        jr = colsum(w :* (A[., TMeq] :* X + G[., TMeq] :* Dv)) / sum(w)
        return
    }
    fv = tokens(subinstr(f[2], "=", " "))
    L = strtoreal(fv[2])
    ov2 = (ovn, fv[1])
    ov2v = (ovv, L)
    X1 = tmata_X(mode, ov2, ov2v)
    tmi_stat(stat, tmi_index(X1, beta, mode, 1), m, G, GG)
    if (f[1] == "pm") {
        est = sum(w :* m) / sum(w)
        jr = colsum(w :* G[., TMeq] :* X1) / sum(w)
        return
    }
    R = strtoreal(fv[3])
    ov2v[cols(ov2v)] = R
    X0 = tmata_X(mode, ov2, ov2v)
    tmi_stat(stat, tmi_index(X0, beta, mode, 1), m0, G0, GG0)
    est = sum(w :* (m - m0)) / sum(w)
    jr = colsum(w :* (G[., TMeq] :* X1 - G0[., TMeq] :* X0)) / sum(w)
}

// a block of items; groups separated by "/" give the contrasts' groups
void tmi_block(string scalar stat, string scalar items, real scalar contrast)
{
    real matrix b, V, JM, C
    real rowvector E, jr
    real colvector beta
    real scalar k, i, est, g0, n
    string rowvector it
    real rowvector grp
    b = st_matrix("TMB")
    V = st_matrix("TMV")
    beta = b'
    it = tokens(items, ";/")
    E = J(1, 0, .)
    JM = J(0, cols(b), .)
    grp = J(1, 0, .)
    g0 = 1
    for (i = 1; i <= cols(it); i++) {
        if (it[i] == ";") continue
        if (it[i] == "/") {
            g0++
            continue
        }
        tmi_item(it[i], stat, beta, est, jr)
        E = (E, est)
        JM = (JM \ jr)
        grp = (grp, g0)
    }
    if (contrast) {
        n = cols(E)
        C = J(0, n, .)
        for (i = 1; i <= n; i++) {
            // nested: Mata evaluates both sides of &, and grp[0] is invalid
            if (i > 1) {
                if (grp[i] == grp[i - 1]) continue
            }
            for (k = i + 1; k <= n; k++) {
                if (grp[k] != grp[i]) break
                C = C \ ((1..n) :== k) - ((1..n) :== i)
            }
        }
        E = (C * E')'
        JM = C * JM
    }
    st_matrix("TME", E)
    st_matrix("TMVV", JM * V * JM')
}
end

* tmi_setup <model> <link> <wvar> <offvar>: after a fit, the identified
* columns of every equation but ancillary ones (eq "/"), numbered in order
capture program drop tmi_setup
program define tmi_setup
    args model link wvar offvar
    local bn : colnames e(b)
    local bq : coleq e(b)
    local cols ""
    local eqs ""
    local idx ""
    local eqlist ""
    local j = 0
    foreach b of local bn {
        local ++j
        local q : word `j' of `bq'
        if "`q'" == "/" continue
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
    mata: st_matrix("TMB", st_matrix("e(b)")[1, strtoreal(tokens("`idx'"))])
    mata: st_matrix("TMV", st_matrix("e(V)")[strtoreal(tokens("`idx'")), strtoreal(tokens("`idx'"))])
    tempvar touse
    quietly generate byte `touse' = e(sample)
    mata: TMmodel = "`model'"
    mata: TMlink = "`link'"
    local vars "x1 x2 treat x3 f1 f2 f3 g50 x4 x5 x6 w big1 x2m"
    * further base variables (global T_MIVARS) and the map of generated
    * transformed covariates (global T_TVMAP, as terms_stata_mata.do's
    * tmata_load takes it), both empty but in 85
    local vars "`vars' $T_MIVARS"
    mata: tmi_load("`cols'", "`eqs'", "`vars'", "`touse'", "`wvar'", "`offvar'", "$T_TVMAP")
    global T_MCOLS "`cols'"
end

* tmi_block <block> <eq> <stat> <items> <names> [contrast]
capture program drop tmi_block
program define tmi_block
    args block eq stat items names contrast
    local c = cond("`contrast'" != "", 1, 0)
    mata: tmi_block("`stat'", "`items'", `c')
    tmata_post `block' "`eq'" "`names'"
end

* tmi_xcheck <blocks>: the blocks margins posted for the current model, case
* and spec renamed x_<block> (reported cross-checks, not references)
capture program drop tmi_xcheck
program define tmi_xcheck
    foreach b of local 0 {
        frame T: quietly replace block = "x_`b'" if block == "`b'" & family == "$T_FAM" & model == "$T_MODEL" & case == "$T_CASE" & spec == "$T_SPEC"
    }
end

* tmi_main <eq> <stat> <wsum>: the main model's blocks for one statistic,
* as tmain_margins posts them, from the Mata formulas (tmata_main's
* structure). The variables: x1, x2, treat, x3 (covariates; extra
* covariates in the global T_MCOVS, generated transformed ones by their
* names), f1 and f2 (factors, levels 1 to 3, the first the reference).
capture program drop tmi_main
program define tmi_main
    args eq stat wsum
    local covs "x1 x2 treat x3 $T_MCOVS"
    * the items of the AME and MEM: each covariate, each non-reference level
    foreach mode in data means {
        local it ""
        local nm ""
        foreach v of local covs {
            local it "`it';cov|`v'|`mode'|-"
            local nm "`nm' `v'|"
        }
        foreach f in f1 f2 {
            forvalues l = 2/3 {
                local it "`it';dc|`f'=`l'=1|`mode'|-"
                local nm "`nm' `l'.`f'|"
            }
        }
        local blk = cond("`mode'" == "data", "ame", "mem")
        tmi_block `blk' "`eq'" `stat' "`it'" "`nm'"
    }
    foreach f in f1 f2 {
        local it ""
        local nm ""
        forvalues l = 1/3 {
            local it "`it';pm|`f'=`l'|data|-"
            local nm "`nm' `l'.`f'|"
        }
        tmi_block pm_`f' "`eq'" `stat' "`it'" "`nm'"
    }
    tmoder x2 "`wsum'"
    local lo : display %24.17g r(lo)
    local m : display %24.17g r(m)
    local hi : display %24.17g r(hi)
    local lo = trim("`lo'")
    local m = trim("`m'")
    local hi = trim("`hi'")
    * cme_x1_x2 and its differences; at the user's values; at treat's two
    foreach set in "cme_x1_x2|dif_x1_x2|x2|`lo' `m' `hi'" "cmeu_x1_x2|difu_x1_x2|x2|-1 0.5 2 9" "cme_x1_treat|dif_x1_treat|treat|0 1" {
        tokenize "`set'", parse("|")
        local bc "`1'"
        local bd "`3'"
        local mv "`5'"
        local vals "`7'"
        local it ""
        local nm ""
        local nd ""
        local j = 0
        foreach z of local vals {
            local ++j
            local it "`it';cov|x1|data|`mv'=`z'"
            local nm "`nm' x1|at`j'"
            if `j' > 1 local nd "`nd' x1|at`j'vs1"
        }
        tmi_block `bc' "`eq'" `stat' "`it'" "`nm'"
        tmi_block `bd' "`eq'" `stat' "`it'" "`nd'" contrast
    }
    * x2 at each level of f1
    local it ""
    local nm ""
    local nd ""
    forvalues l = 1/3 {
        local it "`it';cov|x2|data|f1=`l'"
        local nm "`nm' x2|`l'.f1"
        if `l' > 1 local nd "`nd' x2|`l'vs1.f1"
    }
    tmi_block cme_x2_f1 "`eq'" `stat' "`it'" "`nm'"
    tmi_block dif_x2_f1 "`eq'" `stat' "`it'" "`nd'" contrast
    * f1's levels at each level of f2, and at x2's values
    foreach set in "f2|1 2 3|cme_f1_f2|dif_f1_f2" "x2|`lo' `m' `hi'|cme_f1_x2|dif_f1_x2" {
        tokenize "`set'", parse("|")
        local mv "`1'"
        local vals "`3'"
        local bc "`5'"
        local bd "`7'"
        local it ""
        local nm ""
        local nd ""
        forvalues l1 = 2/3 {
            if `l1' == 3 local it "`it'/"
            local j = 0
            foreach z of local vals {
                local ++j
                local it "`it';dc|f1=`l1'=1|data|`mv'=`z'"
                local lab = cond("`mv'" == "f2", "`z'.f2", "at`j'")
                local labd = cond("`mv'" == "f2", "`j'vs1.f2", "at`j'vs1")
                local nm "`nm' `l1'.f1|`lab'"
                if `j' > 1 local nd "`nd' `l1'.f1|`labd'"
            }
        }
        tmi_block `bc' "`eq'" `stat' "`it'" "`nm'"
        tmi_block `bd' "`eq'" `stat' "`it'" "`nd'" contrast
    }
end

* tmi_edge <case> <eq> <stat> <wsum>: an edge case's blocks, as
* tedge_margins posts them (82's edgemata): the AME of every covariate and
* factor level of the terms in global T_ETERMS (the edge case's terms, and
* for ZI the inflation equation's), t01's CME of x1 at x2's default values,
* t03's predictive margins of f1
capture program drop tmi_edge
program define tmi_edge
    args e eq stat wsum
    local terms "$T_ETERMS"
    local covs ""
    local facs ""
    local parts = subinstr("`terms'", "#", " ", .)
    foreach p of local parts {
        if substr("`p'", 1, 2) == "i." {
            local v = substr("`p'", 3, .)
            local facs : list facs | v
        }
        else {
            local v = cond(substr("`p'", 1, 2) == "c.", substr("`p'", 3, .), "`p'")
            local covs : list covs | v
        }
    }
    local it ""
    local nm ""
    foreach v of local covs {
        * a covariate whose every column is omitted (T07's x5) has no effect
        local inx 0
        foreach c in $T_MCOLS {
            local cc = subinstr("`c'", "#", " ", .)
            foreach q of local cc {
                if "`q'" == "`v'" | "`q'" == "c.`v'" local inx 1
            }
        }
        if !`inx' {
            tp ame "`eq'" "`v'" "" omitted 1
            continue
        }
        local it "`it';cov|`v'|data|-"
        local nm "`nm' `v'|"
    }
    foreach f of local facs {
        quietly levelsof `f' if e(sample), local(lv)
        local ref : word 1 of `lv'
        foreach l of local lv {
            if `l' == `ref' continue
            local it "`it';dc|`f'=`l'=`ref'|data|-"
            local nm "`nm' `l'.`f'|"
        }
    }
    tmi_block ame "`eq'" `stat' "`it'" "`nm'"
    if "`e'" == "t01" {
        tmoder x2 "`wsum'"
        local lo : display %24.17g r(lo)
        local m : display %24.17g r(m)
        local hi : display %24.17g r(hi)
        local lo = trim("`lo'")
        local m = trim("`m'")
        local hi = trim("`hi'")
        tmi_block cme_x1_x2 "`eq'" `stat' ";cov|x1|data|x2=`lo';cov|x1|data|x2=`m';cov|x1|data|x2=`hi'" "x1|at1 x1|at2 x1|at3"
    }
    if "`e'" == "t03" tmi_block pm_f1 "`eq'" `stat' ";pm|f1=1|data|-;pm|f1=2|data|-;pm|f1=3|data|-" "1.f1| 2.f1| 3.f1|"
end
