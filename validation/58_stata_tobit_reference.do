* 58_stata_tobit_reference.do
*
* The Stata references for the Tobit and truncated regression analyses
* (TOBIT_SPEC.md, Section 4, "The reference grid"): tobit on sim_tobit and
* truncreg on sim_truncated, each at tight tolerances and polished by the ml
* evaluator limml (57a_stata_tobit_ml.do), seven cases each. It runs once: its
* files are reference files, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\58_stata_tobit_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do.
*
* Reads   validation/data/sim_tobit.dta and sim_truncated.dta (script 56), or
*         those in the folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/58_stata_tobit_reference.log
*         <refdir>/stata_limreg_tobit.dta and stata_limreg_truncated.dta;
*         <refdir> the folder named by the environment variable
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log goes to the same folder when RAIDERMETRICS_REF_DIR is set
*
* The model: the outcome on x1, x2 and i.f1. The cases (all at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)):
*   Tobit, contrib_pct:
*     two_oim, two_robust, two_cluster, two_pw_robust, two_pw_cluster
*                 limits 0 and 15; vce(oim), vce(robust),
*                 vce(cluster cluster_id), [pweight = w] with robust and
*                 clustered SEs
*     lower_oim   the lower limit 0 only (the rows at 15 are values)
*     upper_oim   the upper limit 15 only (the rows at 0 are values)
*   Truncated regression, assets_k:
*     lower_oim, lower_robust, lower_cluster, lower_pw_robust, lower_pw_cluster
*                 truncated below at 250
*     two_oim, two_robust   the rows with assets_k < 700, truncated to
*                 (250, 700)
* The polish, for each case: the command at the tight tolerances (r(430)
* accepted when e(b) was posted: truncreg stops so at the maximum; T0), then
* limml from its e(b), the last element turned into ln sigma (tobit's
* var(e.y): 0.5 ln; truncreg's sigma: ln), with the same weights and vce.
* Asserted: limml converged (standardized gradient below 1e-10) and its ll
* within 1e-10 relative of the command's. The command's own b is recorded
* (family behavior), not asserted: truncreg stops short (TOBIT_SPEC.md,
* Section 4, "Notes on references"). The intercept-only model is fitted and
* polished the same way, for ll_0.
*
* Families (column family), for each case, in limml's parameterization
* (b, ln sigma):
*   coef      r(table) of the polished fit: b, se, z, pvalue, ll, ul (term
*             lnsigma included)
*   vcov      e(V)
*   scale     sigma = exp(ln sigma), its delta-method se, and lb, ub = exp()
*             of ln sigma's interval
*   fit       N, N_clust, sum_w, ll, ll_0, the model test (LR = 2 (ll - ll_0)
*             under model-based SEs without weights, else the Wald test of the
*             slopes with the polished V), its df and p; unweighted: AIC and
*             BIC (p = e(rank) = k + 1, the base level not counted) and their
*             df
*   summary   Tobit: the rows at or below the lower limit, between, at or
*             above the upper limit, and their weighted shares; truncated: N,
*             mean, SD, minimum, maximum
*   m_<stat>_<type>  the margins, computed in Mata from the polished b and V
*             by TOBIT_SPEC.md Section 1's formulas with analytic Jacobians:
*             stat xb, ystar, e, pr (truncated: xb, e, pr), type ame (each
*             covariate's average derivative, each level's average change from
*             the reference level), mem (the same at the weighted means of the
*             design columns) and avg (the average prediction); quantities b,
*             se and V, and at for mem; the limits are the case's own
*   behavior  the command's own e(ll), e(chi2), e(chi2type), e(r2_p), its
*             return code and e(converged), mreldif of its b (in limml's
*             parameterization) from the polished b, and limml's
*             std_gradient, polish_steps, ml_rc
*   mbeh_<stat>_<type>  Stata's margins on the command's own fit (numerical
*             derivatives; T0), recorded as behavior: b and V
* Long form: family, model, case, term, col, quantity, value (double),
* strvalue. Term names without the equation: x1, x2, 1b.f1, 2.f1, 3.f1,
* _cons, lnsigma.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
local datadir "validation/data"
if "`refdir'" != "" {
    local logdir = subinstr("`refdir'", "\", "/", .)
    local datadir "`logdir'"
}
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
foreach m in tobit truncated {
    capture confirm file "`refdir'/stata_limreg_`m'.dta"
    if _rc == 0 {
        display as error "`refdir'/stata_limreg_`m'.dta exists; reference files are never overwritten"
        exit 602
    }
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/58_stata_tobit_reference.log", replace text name(tr)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; data folder `datadir'; reference folder `refdir'"
which tobit
which truncreg
do validation/57a_stata_tobit_ml.do

capture frame drop F_ref
frame create F_ref str20 family str10 model str16 case str40 term str40 col str24 quantity double value str244 strvalue

capture program drop rpost
program define rpost
    args family model case term col quantity value strvalue
    frame post F_ref ("`family'") ("`model'") ("`case'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* A term's name without its equation; /lnsigma, /var(e.y) and /sigma as
* "lnsigma"
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "lnsigma|var\(e\.|sigma") local nm "lnsigma"
    else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    return local name "`nm'"
end

capture program drop post_rt
program define post_rt
    args family model case T V
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            rpost `family' `model' `case' "`r(name)'" "" `q' `T'[`i',`j']
        }
    }
    if "`V'" != "" {
        local names : colfullnames `V'
        local k = colsof(`V')
        forvalues i = 1/`k' {
            forvalues j = 1/`k' {
                local ti : word `i' of `names'
                local tj : word `j' of `names'
                canon `ti'
                local ni "`r(name)'"
                canon `tj'
                rpost `family' `model' `case' "`ni'" "`r(name)'" V `V'[`i',`j']
            }
        }
    }
end

* Fit with the command and polish with limml. Arguments: model (tobit or
* truncated), case ("" for the intercept-only fit), the command line's
* options, limml's options, then the varlist with weights and if. Leaves
* limml's e() in place; returns r(ll), r(converged) and the behavior values.
capture program drop polish
program define polish, rclass
    gettoken model 0 : 0
    gettoken case 0 : 0
    gettoken copts 0 : 0
    gettoken mopts 0 : 0
    local cmd = cond("`model'" == "tobit", "tobit", "truncreg")
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    capture noisily `cmd' `0', `copts' `TOL'
    local crc = _rc
    assert inlist(`crc', 0, 430)
    confirm matrix e(b)
    local cconv = e(converged)
    local cll = e(ll)
    local cchi2 = e(chi2)
    local cr2p = e(r2_p)
    local cchi2type "`e(chi2type)'"
    tempname BC
    matrix `BC' = e(b)
    local p = colsof(`BC')
    if "`model'" == "tobit" matrix `BC'[1, `p'] = 0.5 * ln(`BC'[1, `p'])
    else matrix `BC'[1, `p'] = ln(`BC'[1, `p'])
    estimates store CMD_FIT
    quietly limml `0', `mopts' tolopts(`TOL') from(`BC')
    local conv = e(converged)
    local d_ll = reldif(e(ll), `cll')
    tempname BP
    matrix `BP' = e(b)
    local d_b = mreldif(`BP', `BC')
    display as result "  polish (`model' `case'): limml converged " `conv' ", polish steps " e(polish_steps) ", standardized gradient " %9.3e e(std_gradient) ///
        "; against `cmd' (rc `crc'): ll " %9.3e `d_ll' ", b " %9.3e `d_b'
    assert `conv' == 1 & `d_ll' < 1e-10
    if "`case'" != "" {
        rpost behavior `model' `case' "" "" command_rc `crc'
        rpost behavior `model' `case' "" "" command_converged `cconv'
        rpost behavior `model' `case' "" "" command_ll `cll'
        rpost behavior `model' `case' "" "" command_chi2 `cchi2'
        rpost behavior `model' `case' "" "" command_r2_p `cr2p'
        rpost behavior `model' `case' "" "" command_chi2type . "`cchi2type'"
        rpost behavior `model' `case' "" "" mreldif_b_command `d_b'
        rpost behavior `model' `case' "" "" reldif_ll_command `d_ll'
        foreach s in std_gradient max_gradient polish_steps ml_rc ml_converged ic {
            rpost behavior `model' `case' "" "" `s' e(`s')
        }
    }
    return scalar ll = e(ll)
end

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

// The statistic and its derivatives in (mu, s); a, b missing for infinite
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

// Margins: est (row) and their V. X n x k (the base level's column 0), b
// 1 x (k + 1) (ln sigma last), w weights, limits a, bb; cont and fac the
// column indices of the covariates and of the non-reference levels
void lim_marg(string scalar stat, string scalar type, real rowvector b, real matrix V, real matrix X, real colvector w,
              real scalar a, real scalar bb, real rowvector cont, real rowvector fac, string scalar estname, string scalar vname)
{
    real scalar k, sig, W, j, c
    real colvector beta, wu, m, mmu, ms, mmumu, mmus, m1, m1mu, m1s, d1, d2, e0, e0mu, e0s, e0mumu, e0mus
    real matrix Xu, X0, X1, Jm
    real rowvector est
    k = cols(X)
    beta = b[1, 1..k]'
    sig = exp(b[1, k + 1])
    W = sum(w)
    if (type == "mem") {
        Xu = colsum(X :* w) :/ W
        wu = 1
    }
    else {
        Xu = X
        wu = w
    }
    est = J(1, 0, .)
    Jm = J(0, k + 1, .)
    lim_stat(stat, Xu * beta, sig, a, bb, m, mmu, ms, mmumu, mmus)
    if (type == "avg") {
        est = sum(wu :* m) / sum(wu)
        Jm = (colsum(wu :* mmu :* Xu) :/ sum(wu), sum(wu :* ms) / sum(wu))
    }
    else {
        for (j = 1; j <= cols(cont); j++) {
            c = cont[j]
            est = est, sum(wu :* mmu) / sum(wu) * beta[c]
            Jm = Jm \ ((colsum(wu :* mmumu :* Xu) :/ sum(wu)) :* beta[c] + (sum(wu :* mmu) / sum(wu)) :* ((1..k) :== c), sum(wu :* mmus) / sum(wu) * beta[c])
        }
        X0 = Xu
        X0[., fac] = J(rows(Xu), cols(fac), 0)
        lim_stat(stat, X0 * beta, sig, a, bb, e0, e0mu, e0s, e0mumu, e0mus)
        for (j = 1; j <= cols(fac); j++) {
            X1 = X0
            X1[., fac[j]] = J(rows(Xu), 1, 1)
            lim_stat(stat, X1 * beta, sig, a, bb, m1, m1mu, m1s, d1, d2)
            est = est, sum(wu :* (m1 - e0)) / sum(wu)
            Jm = Jm \ (colsum(wu :* (m1mu :* X1 - e0mu :* X0)) :/ sum(wu), sum(wu :* (m1s - e0s)) / sum(wu))
        }
    }
    st_matrix(estname, est)
    st_matrix(vname, Jm * V * Jm')
}
end

* Post a Mata margin: est E (row) and V MV, with the term names in local terms
capture program drop post_marg
program define post_marg
    args family model case E MV terms
    local k = colsof(`E')
    forvalues i = 1/`k' {
        local ti : word `i' of `terms'
        rpost `family' `model' `case' "`ti'" "" b `=`E'[1, `i']'
        rpost `family' `model' `case' "`ti'" "" se `=sqrt(`MV'[`i', `i'])'
        forvalues j = 1/`k' {
            local tj : word `j' of `terms'
            rpost `family' `model' `case' "`ti'" "`tj'" V `=`MV'[`i', `j']'
        }
    }
end

* ------------------------------------------------------------------ the fits
foreach model in tobit truncated {
    if "`model'" == "tobit" {
        use "`datadir'/sim_tobit.dta", clear
        rename contrib_pct y
        local cases two_oim two_robust two_cluster two_pw_robust two_pw_cluster lower_oim upper_oim
        local stats xb ystar e pr
    }
    else {
        use "`datadir'/sim_truncated.dta", clear
        rename assets_k y
        local cases lower_oim lower_robust lower_cluster lower_pw_robust lower_pw_cluster two_oim two_robust
        local stats xb e pr
    }
    generate byte d1 = 0
    generate byte d2 = f1 == 2
    generate byte d3 = f1 == 3
    generate byte one = 1
    tempfile base
    save `base'
    foreach c of local cases {
        display as text _n "================ `model' `c'"
        use `base', clear
        local L = .
        local U = .
        if "`model'" == "tobit" {
            if inlist(substr("`c'", 1, 3), "two", "low") local L = 0
            if inlist(substr("`c'", 1, 3), "two", "upp") local U = 15
            generate double lo = cond(!missing(`L') & y <= `L', ., cond(!missing(`U') & y >= `U', `U', y))
            generate double hi = cond(!missing(`L') & y <= `L', `L', cond(!missing(`U') & y >= `U', ., y))
            generate double ta = .
            generate double tb = .
            local lims ""
            if !missing(`L') local lims "ll(`L')"
            if !missing(`U') local lims "`lims' ul(`U')"
        }
        else {
            local L = 250
            if substr("`c'", 1, 3) == "two" {
                local U = 700
                keep if y < 700
            }
            generate double lo = y
            generate double hi = y
            generate double ta = `L'
            generate double tb = cond(missing(`U'), ., `U')
            local lims "ll(`L')"
            if !missing(`U') local lims "`lims' ul(`U')"
        }
        local wexp ""
        local wv "one"
        if strpos("`c'", "_pw_") {
            local wexp "[pweight = w]"
            local wv "w"
        }
        local vce "vce(oim)"
        if strpos("`c'", "robust") local vce "vce(robust)"
        if strpos("`c'", "cluster") local vce "vce(cluster cluster_id)"
        local mopts "lo(lo) hi(hi) ta(ta) tb(tb) `vce'"
        * the intercept-only model, polished, then the model
        polish `model' "" "`lims' `vce'" "`mopts'" y `wexp'
        local ll0 = r(ll)
        polish `model' `c' "`lims' `vce'" "`mopts'" y x1 x2 i.f1 `wexp'
        local ll = r(ll)
        tempname B V T E MV AT
        matrix `B' = e(b)
        matrix `V' = e(V)
        quietly ereturn display
        matrix `T' = r(table)
        post_rt coef `model' `c' `T'
        post_rt vcov `model' `c' `T' `V'
        local p = colsof(`B')
        local ls = `B'[1, `p']
        local sls = sqrt(`V'[`p', `p'])
        * every expression is evaluated before rpost sees it: args splits on spaces
        rpost scale `model' `c' sigma "" b `=exp(`ls')'
        rpost scale `model' `c' sigma "" se `=exp(`ls') * `sls''
        rpost scale `model' `c' sigma "" ll `=exp(`ls' - invnormal(0.975) * `sls')'
        rpost scale `model' `c' sigma "" ul `=exp(`ls' + invnormal(0.975) * `sls')'
        * fit
        rpost fit `model' `c' "" "" N e(N)
        rpost fit `model' `c' "" "" N_clust e(N_clust)
        quietly summarize `wv' if e(sample), meanonly
        local W = r(sum)
        rpost fit `model' `c' "" "" sum_w `W'
        rpost fit `model' `c' "" "" ll `ll'
        rpost fit `model' `c' "" "" ll_0 `ll0'
        if "`vce'" == "vce(oim)" & "`wexp'" == "" {
            local lr = 2 * (`ll' - `ll0')
            rpost fit `model' `c' "" "" test_chi2 `lr'
            rpost fit `model' `c' "" "" test_df 4
            rpost fit `model' `c' "" "" test_p `=chi2tail(4, `lr')'
            rpost fit `model' `c' "" "" test_type . "LR"
        }
        else {
            mata: b_ = st_matrix("`B'"); V_ = st_matrix("`V'"); s_ = (1, 2, 4, 5); ///
                st_numscalar("WALD_", b_[s_] * invsym(V_[s_, s_]) * b_[s_]')
            rpost fit `model' `c' "" "" test_chi2 scalar(WALD_)
            rpost fit `model' `c' "" "" test_df 4
            rpost fit `model' `c' "" "" test_p `=chi2tail(4, scalar(WALD_))'
            rpost fit `model' `c' "" "" test_type . "Wald"
        }
        if "`wexp'" == "" {
            * the free parameters: e(rank), not colsof(e(b)), which counts the
            * base level's column
            local np = e(rank)
            rpost fit `model' `c' "" "" aic `=-2 * `ll' + 2 * `np''
            rpost fit `model' `c' "" "" bic `=-2 * `ll' + ln(e(N)) * `np''
            rpost fit `model' `c' "" "" ic_df `np'
        }
        * summary
        if "`model'" == "tobit" {
            tempvar g
            quietly generate byte `g' = cond(!missing(`L') & y <= `L', 1, cond(!missing(`U') & y >= `U', 3, 2)) if e(sample)
            forvalues j = 1/3 {
                local nm : word `j' of left uncensored right
                quietly count if `g' == `j'
                rpost summary `model' `c' "`nm'" "" n r(N)
                quietly summarize `wv' if `g' == `j', meanonly
                rpost summary `model' `c' "`nm'" "" wshare `=cond(r(N) > 0, r(sum), 0) / `W''
            }
        }
        else {
            quietly summarize y if e(sample)
            foreach s in N mean sd min max {
                rpost summary `model' `c' "" "" `s' r(`s')
            }
        }
        * the margins in Mata (b and V of limml: x1 x2 1b.f1 2.f1 3.f1 _cons lnsigma)
        local bn : colnames `B'
        assert "`bn'" == "x1 x2 1b.f1 2.f1 3.f1 _cons lnsigma"
        preserve
        quietly keep if e(sample)
        mata: X_ = st_data(., ("x1", "x2", "d1", "d2", "d3", "one")); w_ = st_data(., "`wv'")
        foreach st of local stats {
            foreach ty in ame mem avg {
                mata: lim_marg("`st'", "`ty'", st_matrix("`B'"), st_matrix("`V'"), X_, w_, `L', `U', (1, 2), (4, 5), "`E'", "`MV'")
                local terms = cond("`ty'" == "avg", "_cons", "x1 x2 2.f1 3.f1")
                post_marg m_`st'_`ty' `model' `c' `E' `MV' "`terms'"
                if "`ty'" == "mem" {
                    * the weighted means of the covariates and of each level's indicator
                    foreach v in x1 x2 l1 l2 l3 {
                        if substr("`v'", 1, 1) == "l" {
                            local l = substr("`v'", 2, 1)
                            tempvar ind
                            quietly generate byte `ind' = f1 == `l'
                            quietly summarize `ind' [aweight = `wv']
                            rpost m_`st'_`ty' `model' `c' "`l'.f1" "" at r(mean)
                            drop `ind'
                        }
                        else {
                            quietly summarize `v' [aweight = `wv']
                            rpost m_`st'_`ty' `model' `c' "`v'" "" at r(mean)
                        }
                    }
                }
            }
        }
        restore
        * Stata's margins on the command's own fit, as behavior
        estimates restore CMD_FIT
        local a = cond(missing(`L'), ".", "`L'")
        local bb = cond(missing(`U'), ".", "`U'")
        foreach st of local stats {
            local pr "predict(`st'(`a', `bb'))"
            if "`st'" == "xb" local pr "predict(xb)"
            foreach ty in ame mem {
                local at = cond("`ty'" == "mem", "atmeans", "")
                capture quietly margins, dydx(*) `pr' `at'
                if _rc continue
                matrix `E' = r(b)
                matrix `MV' = r(V)
                local mn : colnames `E'
                local k = colsof(`E')
                forvalues i = 1/`k' {
                    local ti : word `i' of `mn'
                    rpost mbeh_`st'_`ty' `model' `c' "`ti'" "" b `=`E'[1, `i']'
                    rpost mbeh_`st'_`ty' `model' `c' "`ti'" "" se `=sqrt(`MV'[`i', `i'])'
                }
            }
        }
        display as text "  ll " %21.0g `ll' ", ll_0 " %21.0g `ll0' ", sigma " %12.8f exp(`ls')
    }
}

foreach m in tobit truncated {
    frame F_ref {
        preserve
        keep if model == "`m'"
        compress
        save "`refdir'/stata_limreg_`m'.dta"
        display as text "wrote `refdir'/stata_limreg_`m'.dta: " _N " rows"
        restore
    }
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close tr
