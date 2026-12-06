* terms_stata_mata.do
*
* The margins of the Tobit family (Tobit, truncated and interval regression)
* with terms, computed in Mata from the analytic formulas at the polished
* estimates, for do-files 82, 83 and 85: Stata's margins command is not
* accurate to 1e-6 on these models (its numerical Jacobian in the parameters;
* TOBIT_SPEC.md, Section 1 and "Notes on references"), so the Stata
* references for their margins are computed here, as script 58 computes the
* main-effects ones. Each do-file reads it with -include- after
* terms_stata_lib.do. Not a pipeline step, so not numbered.
*
* The statistics and their derivatives in (mu, s), s = ln sigma, are script
* 58's lim_stat() (the latent mean xb; Pr(a < y* < b), pr; E(y | a < y < b),
* e; E(y) censored at a and b, ystar), copied unchanged. The design comes
* from the names of its columns, as Stata writes them ("x1", "2.f1",
* "c.x1#c.x2", "2.f1#c.x2", "2.f1#3.f2", "c.x3#c.x3", "_cons"): a column is
* the product of its components, a covariate component its value (or, for a
* generated log or IHS variable declared in the map, ln or asinh of the base
* variable), a factor component the level's indicator. Its derivative in a
* base covariate follows by the product rule and the transformation's
* derivative (INTERACTIONS_SPEC.md, Section 2.2). A state is the data (every
* row), or the means (one row: each base covariate at its weighted mean,
* each factor level's indicator at its weighted share; Section 3.4), with
* overrides (a covariate or a factor set to a value or level in every row).
* The margins of Sections 3.2 to 3.5 with their analytic Jacobians in (b,
* ln sigma):
*   cov  the average of m_mu d_v, d_v = D_v b; J = (mean(m_mumu d_v X + m_mu
*        D_v), mean(m_mus d_v))
*   dc   the average of m(X1) - m(X0); J = (mean(m_mu(X1) X1 - m_mu(X0) X0),
*        mean(m_s(X1) - m_s(X0)))
*   pm   the average of m(X1); J = (mean(m_mu X1), mean(m_s))
* in a state, weighted by the weights (one row at the means: weight 1); V =
* J V_theta J'. Differences (Section 3.7) by a contrast of the items.
*
* tmata_load <cols> <vars> <touse> <wvar> <tvmap>   loads the design's column
*     names, the data of the base variables and factors, the weights and the
*     map of transformed variables ("lninc:income:log ihsw:wealth:ihs")
* tmata_block <block> <eq> <stat> <a> <b> <items> <names> [<contrast>]
*     computes the items (";" between them) of one statistic at the polished
*     b and V (matrices TMB, TMV) and posts them; names gives each item's
*     "term|col"; contrast "g" posts each item but the first of its group as
*     its difference from the group's first (groups given by "/" in items)

mata:
real colvector lim_logdiff(real colvector zl, real colvector zu)
{
    real colvector out
    real scalar i
    out = J(rows(zl), 1, .)
    for (i = 1; i <= rows(zl); i++) {
        if (zl[i] >= . & zu[i] >= .) out[i] = 0
        else if (zl[i] >= .) out[i] = lnnormal(zu[i])
        else if (zu[i] >= .) out[i] = lnnormal(-zl[i])
        else if (zl[i] > 0) out[i] = lnnormal(-zl[i]) + ln1m(exp(lnnormal(-zu[i]) - lnnormal(-zl[i])))
        else out[i] = lnnormal(zu[i]) + ln1m(exp(lnnormal(zl[i]) - lnnormal(zu[i])))
    }
    return(out)
}

void lim_stat(string scalar stat, real colvector mu, real scalar sig, real scalar a, real scalar b,
              real colvector m, real colvector mmu, real colvector ms, real colvector mmumu, real colvector mmus)
{
    real scalar n
    real colvector aa, bb, logP, P, ra, rb, a0, b0, lam, Bp, Qp, Bmp, Bsp, lmu, ls, ta, tb
    n = rows(mu)
    aa = (a >= . ? J(n, 1, .) : (a :- mu) :/ sig)
    bb = (b >= . ? J(n, 1, .) : (b :- mu) :/ sig)
    logP = lim_logdiff(aa, bb)
    P = exp(logP)
    ra = (a >= . ? J(n, 1, 0) : exp(lnnormalden(aa) - logP))
    rb = (b >= . ? J(n, 1, 0) : exp(lnnormalden(bb) - logP))
    a0 = (a >= . ? J(n, 1, 0) : aa)
    b0 = (b >= . ? J(n, 1, 0) : bb)
    lam = ra - rb
    Bp = a0 :* ra - b0 :* rb
    Qp = a0:^2 :* ra - b0:^2 :* rb
    Bmp = ((a0:^2 :- 1) :* ra - (b0:^2 :- 1) :* rb) :/ sig
    Bsp = (a0:^3 - a0) :* ra - (b0:^3 - b0) :* rb
    if (stat == "xb") {
        m = mu; mmu = J(n, 1, 1); ms = J(n, 1, 0); mmumu = J(n, 1, 0); mmus = J(n, 1, 0)
    }
    else if (stat == "pr") {
        m = P; mmu = P :* lam :/ sig; ms = P :* Bp; mmumu = P :* Bp :/ sig^2; mmus = P :* (Qp - lam) :/ sig
    }
    else if (stat == "e") {
        lmu = (Bp - lam:^2) :/ sig
        ls = Qp - lam :* Bp
        m = mu + sig :* lam
        mmu = 1 :+ Bp - lam:^2
        ms = sig :* (lam + ls)
        mmumu = Bmp - Bp :* lam :/ sig - 2 :* lam :* lmu
        mmus = Bsp - Bp:^2 - 2 :* lam :* ls
    }
    else {
        ta = (a >= . ? J(n, 1, 0) : a :* normal(aa))
        tb = (b >= . ? J(n, 1, 0) : b :* normal(-bb))
        m = ta + tb + P :* mu + sig :* P :* lam
        mmu = P; ms = sig :* P :* lam; mmumu = P :* lam :/ sig; mmus = P :* Bp
    }
}

void tmata_load(string scalar cols, string scalar vars, string scalar touse, string scalar wvar, string scalar tvmap)
{
    external string rowvector TMcol, TMvar, TMtv, TMtb, TMtf
    external real matrix TMdat
    external real colvector TMw
    string rowvector t, p
    real scalar i
    TMcol = tokens(cols)
    TMvar = tokens(vars)
    TMdat = st_data(., TMvar, touse)
    if (wvar == "") TMw = J(rows(TMdat), 1, 1)
    else TMw = st_data(., wvar, touse)
    t = tokens(tvmap)
    TMtv = J(1, cols(t), ""); TMtb = TMtv; TMtf = TMtv
    for (i = 1; i <= cols(t); i++) {
        p = tokens(subinstr(t[i], ":", " "))
        TMtv[i] = p[1]; TMtb[i] = p[2]; TMtf[i] = p[3]
    }
}

real colvector tmata_data(string scalar v)
{
    external string rowvector TMvar
    external real matrix TMdat
    real scalar j
    for (j = 1; j <= cols(TMvar); j++) if (TMvar[j] == v) return(TMdat[., j])
    _error("tmata: variable " + v + " not loaded")
}

// the base variable and transformation of a covariate component
void tmata_base(string scalar v, string scalar base, string scalar fn)
{
    external string rowvector TMtv, TMtb, TMtf
    real scalar i
    base = v; fn = "id"
    for (i = 1; i <= cols(TMtv); i++) {
        if (TMtv[i] == v) {
            base = TMtb[i]
            fn = TMtf[i]
        }
    }
}

// a state's value of a base covariate (or a factor's indicator of level L):
// mode 0 the data, 1 the means; overrides ovn (names) and ovv (values)
real colvector tmata_x(string scalar base, real scalar mode, string rowvector ovn, real rowvector ovv)
{
    external real colvector TMw
    real scalar j, n
    n = (mode == 1 ? 1 : rows(TMw))
    for (j = 1; j <= cols(ovn); j++) if (ovn[j] == base) return(J(n, 1, ovv[j]))
    if (mode == 1) return(J(1, 1, sum(TMw :* tmata_data(base)) / sum(TMw)))
    return(tmata_data(base))
}
real colvector tmata_ind(string scalar f, real scalar L, real scalar mode, string rowvector ovn, real rowvector ovv)
{
    external real colvector TMw
    real scalar j, n
    n = (mode == 1 ? 1 : rows(TMw))
    for (j = 1; j <= cols(ovn); j++) if (ovn[j] == f) return(J(n, 1, ovv[j] == L))
    if (mode == 1) return(J(1, 1, sum(TMw :* (tmata_data(f) :== L)) / sum(TMw)))
    return(tmata_data(f) :== L)
}

// a component's value (deriv 0) or derivative in its base variable (deriv 1);
// isc returns 1 for a covariate component, with its base
real colvector tmata_comp(string scalar comp, real scalar mode, string rowvector ovn, real rowvector ovv,
                          real scalar deriv, real scalar isc, string scalar base)
{
    string scalar v, fn
    real colvector x
    real scalar dot
    if (regexm(comp, "^([0-9]+)\.(.+)$")) {
        isc = 0; base = ""
        return(tmata_ind(regexs(2), strtoreal(regexs(1)), mode, ovn, ovv))
    }
    v = comp
    if (substr(v, 1, 2) == "c.") v = substr(v, 3, .)
    tmata_base(v, base, fn)
    isc = 1
    x = tmata_x(base, mode, ovn, ovv)
    if (fn == "id") return(deriv ? J(rows(x), 1, 1) : x)
    if (fn == "log") return(deriv ? 1 :/ x : ln(x))
    return(deriv ? 1 :/ sqrt(x:^2 :+ 1) : asinh(x))
}

real matrix tmata_X(real scalar mode, string rowvector ovn, real rowvector ovv)
{
    external string rowvector TMcol
    external real colvector TMw
    real matrix X
    real scalar c, k, n, isc
    string rowvector cp
    string scalar base
    n = (mode == 1 ? 1 : rows(TMw))
    X = J(n, cols(TMcol), 1)
    for (c = 1; c <= cols(TMcol); c++) {
        if (TMcol[c] == "_cons") continue
        cp = tokens(subinstr(TMcol[c], "#", " "))
        for (k = 1; k <= cols(cp); k++) X[., c] = X[., c] :* tmata_comp(cp[k], mode, ovn, ovv, 0, isc, base)
    }
    return(X)
}

real matrix tmata_D(real scalar mode, string rowvector ovn, real rowvector ovv, string scalar v)
{
    external string rowvector TMcol
    external real colvector TMw
    real matrix D
    real colvector p
    real scalar c, k, l, n, isc, isl
    string rowvector cp
    string scalar base, bl
    n = (mode == 1 ? 1 : rows(TMw))
    D = J(n, cols(TMcol), 0)
    for (c = 1; c <= cols(TMcol); c++) {
        if (TMcol[c] == "_cons") continue
        cp = tokens(subinstr(TMcol[c], "#", " "))
        for (k = 1; k <= cols(cp); k++) {
            p = tmata_comp(cp[k], mode, ovn, ovv, 1, isc, base)
            if (!isc | base != v) continue
            for (l = 1; l <= cols(cp); l++) if (l != k) p = p :* tmata_comp(cp[l], mode, ovn, ovv, 0, isl, bl)
            D[., c] = D[., c] + p
        }
    }
    return(D)
}

// parse "x2=1.5,treat=0" into names and values
void tmata_ov(string scalar s, string rowvector ovn, real rowvector ovv)
{
    string rowvector t, p
    real scalar i
    ovn = J(1, 0, ""); ovv = J(1, 0, .)
    if (s == "-" | s == "") return
    t = tokens(subinstr(s, ",", " "))
    for (i = 1; i <= cols(t); i++) {
        p = tokens(subinstr(t[i], "=", " "))
        ovn = (ovn, p[1])
        ovv = (ovv, strtoreal(p[2]))
    }
}

// one item: "type|focal|mode|overrides"; est (scalar) and its Jacobian row
void tmata_item(string scalar item, string scalar stat, real scalar a, real scalar bb, real colvector beta, real scalar sig,
                real scalar est, real rowvector jr)
{
    external real colvector TMw
    string rowvector f, fv, ovn, ov2
    real rowvector ovv, ov2v
    real scalar mode, k, L, R
    real colvector w, d, m, mmu, ms, mmumu, mmus, m0, m0mu, m0s, d1, d2
    real matrix X, Dv, X1, X0
    f = tokens(subinstr(item, "|", " "))
    mode = (f[3] == "means")
    tmata_ov(f[4], ovn, ovv)
    w = (mode == 1 ? 1 : TMw)
    k = rows(beta)
    if (f[1] == "cov") {
        X = tmata_X(mode, ovn, ovv)
        Dv = tmata_D(mode, ovn, ovv, f[2])
        d = Dv * beta
        lim_stat(stat, X * beta, sig, a, bb, m, mmu, ms, mmumu, mmus)
        est = sum(w :* mmu :* d) / sum(w)
        jr = (colsum(w :* (mmumu :* d :* X + mmu :* Dv)) / sum(w), sum(w :* mmus :* d) / sum(w))
        return
    }
    fv = tokens(subinstr(f[2], "=", " "))
    L = strtoreal(fv[2])
    ov2 = (ovn, fv[1])
    ov2v = (ovv, L)
    X1 = tmata_X(mode, ov2, ov2v)
    lim_stat(stat, X1 * beta, sig, a, bb, m, mmu, ms, mmumu, mmus)
    if (f[1] == "pm") {
        est = sum(w :* m) / sum(w)
        jr = (colsum(w :* mmu :* X1) / sum(w), sum(w :* ms) / sum(w))
        return
    }
    R = strtoreal(fv[3])
    ov2v[cols(ov2v)] = R
    X0 = tmata_X(mode, ov2, ov2v)
    lim_stat(stat, X0 * beta, sig, a, bb, m0, m0mu, m0s, d1, d2)
    est = sum(w :* (m - m0)) / sum(w)
    jr = (colsum(w :* (mmu :* X1 - m0mu :* X0)) / sum(w), sum(w :* (ms - m0s)) / sum(w))
}

// a block of items; groups separated by "/" give the contrasts' groups
void tmata_block(string scalar stat, real scalar a, real scalar bb, string scalar items, real scalar contrast)
{
    external string rowvector TMcol
    real matrix b, V, JM, C
    real rowvector E, jr
    real colvector beta
    real scalar sig, k, i, est, g0, n
    string rowvector it
    real rowvector grp
    b = st_matrix("TMB"); V = st_matrix("TMV")
    k = cols(TMcol)
    beta = b[1, 1..k]'; sig = exp(b[1, k + 1])
    it = tokens(items, ";/")
    E = J(1, 0, .); JM = J(0, k + 1, .); grp = J(1, 0, .)
    g0 = 1
    for (i = 1; i <= cols(it); i++) {
        if (it[i] == ";") continue
        if (it[i] == "/") {
            g0++
            continue
        }
        tmata_item(it[i], stat, a, bb, beta, sig, est, jr)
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
            // i is the first of its group: the rest minus it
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

* tmata_post <block> <eq> <names> [df]: post TME and TMVV, the names "term|col"
* in order (z statistics; t on df when given)
capture program drop tmata_post
program define tmata_post
    args block eq names df
    local k = colsof(TME)
    forvalues i = 1/`k' {
        local ni : word `i' of `names'
        gettoken ti ci : ni, parse("|")
        local ci = substr("`ci'", 2, .)
        tempname bb ss zz pp
        scalar `bb' = TME[1,`i']
        scalar `ss' = sqrt(TMVV[`i',`i'])
        scalar `zz' = `bb' / `ss'
        if "`df'" != "" scalar `pp' = 2 * ttail(`df', abs(`zz'))
        else scalar `pp' = 2 * normal(-abs(`zz'))
        tp `block' "`eq'" "`ti'" "`ci'" b `bb'
        tp `block' "`eq'" "`ti'" "`ci'" se `ss'
        tp `block' "`eq'" "`ti'" "`ci'" stat `zz'
        tp `block' "`eq'" "`ti'" "`ci'" p `pp'
        forvalues j = 1/`k' {
            local nj : word `j' of `names'
            tempname vv
            scalar `vv' = TMVV[`i',`j']
            tp `block' "`eq'" "`ni'" "`nj'" V `vv'
        }
    }
end

* tmata_block <block> <eq> <stat> <a> <b> <items> <names> [contrast]
capture program drop tmata_block
program define tmata_block
    args block eq stat a b items names contrast
    local c = cond("`contrast'" != "", 1, 0)
    mata: tmata_block("`stat'", `a', `b', "`items'", `c')
    tmata_post `block' "`eq'" "`names'"
end

* tmata_main <eq> <stat> <a> <b> <wsum>: the main model's blocks for one
* statistic, as tmain_margins posts them for the other families, from the
* Mata formulas. The variables: x1, x2, treat, x3 (covariates; extra
* covariates in the global T_MCOVS, generated transformed ones by their
* names), f1 and f2 (factors, levels 1 to 3, the first the reference).
capture program drop tmata_main
program define tmata_main
    args eq stat a b wsum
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
        tmata_block `blk' "`eq'" `stat' `a' `b' "`it'" "`nm'"
    }
    foreach f in f1 f2 {
        local it ""
        local nm ""
        forvalues l = 1/3 {
            local it "`it';pm|`f'=`l'|data|-"
            local nm "`nm' `l'.`f'|"
        }
        tmata_block pm_`f' "`eq'" `stat' `a' `b' "`it'" "`nm'"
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
        tmata_block `bc' "`eq'" `stat' `a' `b' "`it'" "`nm'"
        tmata_block `bd' "`eq'" `stat' `a' `b' "`it'" "`nd'" contrast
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
    tmata_block cme_x2_f1 "`eq'" `stat' `a' `b' "`it'" "`nm'"
    tmata_block dif_x2_f1 "`eq'" `stat' `a' `b' "`it'" "`nd'" contrast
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
        tmata_block `bc' "`eq'" `stat' `a' `b' "`it'" "`nm'"
        tmata_block `bd' "`eq'" `stat' `a' `b' "`it'" "`nd'" contrast
    }
end
