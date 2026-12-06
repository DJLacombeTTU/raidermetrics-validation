* 64_stata_interval_reference.do
*
* The Stata references for the interval regression analysis (TOBIT_SPEC.md,
* Section 4, "Interval regression: scripts 62 to 67", "The reference grid"):
* intreg on the bands of sim_tobit (contrib_lo, contrib_hi) and on
* sim_interval's mixed and current-status outcomes (script 62), each at
* tight tolerances and polished by the ml evaluator limml
* (57a_stata_tobit_ml.do, unchanged). It runs once: its file is a reference
* file, written without replace (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\64_stata_interval_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do; the
* programs below (rpost, canon, post_rt, the Mata margins, post_marg) are
* script 58's, with polish adapted to intreg.
*
* Reads   validation/data/sim_tobit.dta (script 56; always the committed
*         copy) and validation/data/sim_interval.dta (script 62), the latter
*         from the folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/64_stata_interval_reference.log
*         <refdir>/stata_limreg_interval.dta; <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log goes to the same folder when RAIDERMETRICS_REF_DIR is set
*
* The model: the bounds on x1, x2 and i.f1. The cases (all at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)), by data:
*   band  contrib_lo, contrib_hi: oim, robust, cluster, pw_robust, pw_cluster
*         (vce(oim), vce(robust), vce(cluster cluster_id), [pweight = w] with
*         robust and clustered SEs)
*   mix   mix_lo, mix_hi: the same five
*   cs    cs_lo, cs_hi: oim, robust
* The polish, for each case: intreg at the tight tolerances (r(430) accepted
* when e(b) was posted), then limml from its e(b), with the same weights and
* vce. Asserted: limml converged (standardized gradient below 1e-10) and its
* ll within 1e-10 relative of intreg's. The intercept-only model is fitted
* and polished the same way, for ll_0.
*
* Families (column family), as script 58's, in limml's parameterization (b,
* ln sigma): coef, vcov, scale, fit (N, N_clust, sum_w, ll, ll_0, the model
* test: LR under model-based SEs without weights, else Wald of the slopes;
* unweighted AIC and BIC with p = e(rank)), summary (the Bound Summary: the
* rows exact, interval, no_lower, no_upper, n and their weighted shares),
* behavior (intreg's own e(ll), e(chi2), e(chi2type), e(N_unc), e(N_lc),
* e(N_rc), e(N_int), its return code and e(converged), mreldif of its b from
* the polished b, limml's std_gradient, polish_steps, ml_rc), and the
* margins:
*   m_<lim>_<stat>_<type>  computed in Mata from the polished b and V by
*             TOBIT_SPEC.md Section 1's formulas with analytic Jacobians:
*             stat xb, ystar, e, pr; type ame, mem, avg; the limits (I1-D11)
*             lim two (0, 15) for every data, and for the bands also lower
*             (0, none) and upper (none, 15); quantities b, se, V, and at for
*             mem
*   mbeh_two_<stat>_<type>  Stata's margins on intreg's own fit at (0, 15)
*             (numerical derivatives; T0), recorded as behavior: b and se
* Long form: family, model (the data), case, term, col, quantity, value
* (double), strvalue. Term names without the equation: x1, x2, 1b.f1, 2.f1,
* 3.f1, _cons, lnsigma.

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
capture confirm file "`refdir'/stata_limreg_interval.dta"
if _rc == 0 {
    display as error "`refdir'/stata_limreg_interval.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/64_stata_interval_reference.log", replace text name(tr)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; data folder `datadir'; reference folder `refdir'"
which intreg
do validation/57a_stata_tobit_ml.do

capture frame drop F_ref
frame create F_ref str24 family str10 model str16 case str40 term str40 col str24 quantity double value str244 strvalue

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

* Fit with intreg and polish with limml. Arguments: data (band, mix, cs),
* case ("" for the intercept-only fit), intreg's options, limml's options,
* then the varlist with weights and if. Leaves limml's e() in place; returns
* r(ll). intreg's lnsigma:_cons is limml's ln sigma, so its e(b) is limml's
* start as it is.
capture program drop polish
program define polish, rclass
    gettoken data 0 : 0
    gettoken case 0 : 0
    gettoken copts 0 : 0
    gettoken mopts 0 : 0
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    gettoken y rest : 0
    capture noisily intreg lo hi `rest', `copts' `TOL'
    local crc = _rc
    assert inlist(`crc', 0, 430)
    confirm matrix e(b)
    local cconv = e(converged)
    local cll = e(ll)
    local cchi2 = e(chi2)
    local cchi2type "`e(chi2type)'"
    local nunc = e(N_unc)
    local nlc = e(N_lc)
    local nrc = e(N_rc)
    local nint = e(N_int)
    tempname BC
    matrix `BC' = e(b)
    estimates store CMD_FIT
    quietly limml `0', `mopts' tolopts(`TOL') from(`BC')
    local conv = e(converged)
    local d_ll = reldif(e(ll), `cll')
    tempname BP
    matrix `BP' = e(b)
    local d_b = mreldif(`BP', `BC')
    display as result "  polish (`data' `case'): limml converged " `conv' ", polish steps " e(polish_steps) ", standardized gradient " %9.3e e(std_gradient) ///
        "; against intreg (rc `crc'): ll " %9.3e `d_ll' ", b " %9.3e `d_b'
    assert `conv' == 1 & `d_ll' < 1e-10
    if "`case'" != "" {
        rpost behavior `data' `case' "" "" command_rc `crc'
        rpost behavior `data' `case' "" "" command_converged `cconv'
        rpost behavior `data' `case' "" "" command_ll `cll'
        rpost behavior `data' `case' "" "" command_chi2 `cchi2'
        rpost behavior `data' `case' "" "" command_chi2type . "`cchi2type'"
        rpost behavior `data' `case' "" "" command_N_unc `nunc'
        rpost behavior `data' `case' "" "" command_N_lc `nlc'
        rpost behavior `data' `case' "" "" command_N_rc `nrc'
        rpost behavior `data' `case' "" "" command_N_int `nint'
        rpost behavior `data' `case' "" "" mreldif_b_command `d_b'
        rpost behavior `data' `case' "" "" reldif_ll_command `d_ll'
        foreach s in std_gradient max_gradient polish_steps ml_rc ml_converged ic {
            rpost behavior `data' `case' "" "" `s' e(`s')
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
foreach data in band mix cs {
    if "`data'" == "band" {
        use "validation/data/sim_tobit.dta", clear
        rename (contrib_lo contrib_hi) (lo hi)
        local cases oim robust cluster pw_robust pw_cluster
        local lims two lower upper
    }
    else {
        use "`datadir'/sim_interval.dta", clear
        rename (`data'_lo `data'_hi) (lo hi)
        local cases oim robust cluster pw_robust pw_cluster
        if "`data'" == "cs" local cases oim robust
        local lims two
    }
    keep lo hi x1 x2 f1 cluster_id w
    generate double y = cond(missing(lo), hi, lo)
    generate double ta = .
    generate double tb = .
    generate byte d1 = 0
    generate byte d2 = f1 == 2
    generate byte d3 = f1 == 3
    generate byte one = 1
    tempfile base
    save `base'
    foreach c of local cases {
        display as text _n "================ `data' `c'"
        use `base', clear
        local wexp ""
        local wv "one"
        if strpos("`c'", "pw_") {
            local wexp "[pweight = w]"
            local wv "w"
        }
        local vce "vce(oim)"
        if strpos("`c'", "robust") local vce "vce(robust)"
        if strpos("`c'", "cluster") local vce "vce(cluster cluster_id)"
        local mopts "lo(lo) hi(hi) ta(ta) tb(tb) `vce'"
        * the intercept-only model, polished, then the model
        polish `data' "" "`vce'" "`mopts'" y `wexp'
        local ll0 = r(ll)
        polish `data' `c' "`vce'" "`mopts'" y x1 x2 i.f1 `wexp'
        local ll = r(ll)
        tempname B V T E MV
        matrix `B' = e(b)
        matrix `V' = e(V)
        quietly ereturn display
        matrix `T' = r(table)
        post_rt coef `data' `c' `T'
        post_rt vcov `data' `c' `T' `V'
        local p = colsof(`B')
        local ls = `B'[1, `p']
        local sls = sqrt(`V'[`p', `p'])
        * every expression is evaluated before rpost sees it: args splits on spaces
        rpost scale `data' `c' sigma "" b `=exp(`ls')'
        rpost scale `data' `c' sigma "" se `=exp(`ls') * `sls''
        rpost scale `data' `c' sigma "" ll `=exp(`ls' - invnormal(0.975) * `sls')'
        rpost scale `data' `c' sigma "" ul `=exp(`ls' + invnormal(0.975) * `sls')'
        rpost fit `data' `c' "" "" N e(N)
        rpost fit `data' `c' "" "" N_clust e(N_clust)
        quietly summarize `wv' if e(sample), meanonly
        local W = r(sum)
        rpost fit `data' `c' "" "" sum_w `W'
        rpost fit `data' `c' "" "" ll `ll'
        rpost fit `data' `c' "" "" ll_0 `ll0'
        if "`vce'" == "vce(oim)" & "`wexp'" == "" {
            local lr = 2 * (`ll' - `ll0')
            rpost fit `data' `c' "" "" test_chi2 `lr'
            rpost fit `data' `c' "" "" test_df 4
            rpost fit `data' `c' "" "" test_p `=chi2tail(4, `lr')'
            rpost fit `data' `c' "" "" test_type . "LR"
        }
        else {
            mata: b_ = st_matrix("`B'"); V_ = st_matrix("`V'"); s_ = (1, 2, 4, 5); ///
                st_numscalar("WALD_", b_[s_] * invsym(V_[s_, s_]) * b_[s_]')
            rpost fit `data' `c' "" "" test_chi2 scalar(WALD_)
            rpost fit `data' `c' "" "" test_df 4
            rpost fit `data' `c' "" "" test_p `=chi2tail(4, scalar(WALD_))'
            rpost fit `data' `c' "" "" test_type . "Wald"
        }
        if "`wexp'" == "" {
            local np = e(rank)
            rpost fit `data' `c' "" "" aic `=-2 * `ll' + 2 * `np''
            rpost fit `data' `c' "" "" bic `=-2 * `ll' + ln(e(N)) * `np''
            rpost fit `data' `c' "" "" ic_df `np'
        }
        * the Bound Summary
        tempvar g
        quietly generate byte `g' = cond(lo == hi & !missing(lo), 1, cond(!missing(lo) & !missing(hi), 2, cond(missing(lo), 3, 4))) if e(sample)
        forvalues j = 1/4 {
            local nm : word `j' of exact interval no_lower no_upper
            quietly count if `g' == `j'
            rpost summary `data' `c' "`nm'" "" n r(N)
            quietly summarize `wv' if `g' == `j', meanonly
            rpost summary `data' `c' "`nm'" "" wshare `=cond(r(N) > 0, r(sum), 0) / `W''
        }
        * the margins in Mata (b and V of limml: x1 x2 1b.f1 2.f1 3.f1 _cons lnsigma)
        local bn : colnames `B'
        assert "`bn'" == "x1 x2 1b.f1 2.f1 3.f1 _cons lnsigma"
        preserve
        quietly keep if e(sample)
        mata: X_ = st_data(., ("x1", "x2", "d1", "d2", "d3", "one")); w_ = st_data(., "`wv'")
        foreach lm of local lims {
            local L = cond("`lm'" == "upper", ., 0)
            local U = cond("`lm'" == "lower", ., 15)
            foreach st in xb ystar e pr {
                foreach ty in ame mem avg {
                    mata: lim_marg("`st'", "`ty'", st_matrix("`B'"), st_matrix("`V'"), X_, w_, `L', `U', (1, 2), (4, 5), "`E'", "`MV'")
                    local terms = cond("`ty'" == "avg", "_cons", "x1 x2 2.f1 3.f1")
                    post_marg m_`lm'_`st'_`ty' `data' `c' `E' `MV' "`terms'"
                    if "`ty'" == "mem" {
                        foreach v in x1 x2 l1 l2 l3 {
                            if substr("`v'", 1, 1) == "l" {
                                local l = substr("`v'", 2, 1)
                                tempvar ind
                                quietly generate byte `ind' = f1 == `l'
                                quietly summarize `ind' [aweight = `wv']
                                rpost m_`lm'_`st'_`ty' `data' `c' "`l'.f1" "" at r(mean)
                                drop `ind'
                            }
                            else {
                                quietly summarize `v' [aweight = `wv']
                                rpost m_`lm'_`st'_`ty' `data' `c' "`v'" "" at r(mean)
                            }
                        }
                    }
                }
            }
        }
        restore
        * Stata's margins on intreg's own fit at (0, 15), as behavior
        estimates restore CMD_FIT
        foreach st in xb ystar e pr {
            local pr "predict(`st'(0, 15))"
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
                    rpost mbeh_two_`st'_`ty' `data' `c' "`ti'" "" b `=`E'[1, `i']'
                    rpost mbeh_two_`st'_`ty' `data' `c' "`ti'" "" se `=sqrt(`MV'[`i', `i'])'
                }
            }
        }
        display as text "  ll " %21.0g `ll' ", ll_0 " %21.0g `ll0' ", sigma " %12.8f exp(`ls')
    }
}

frame F_ref {
    compress
    save "`refdir'/stata_limreg_interval.dta"
    display as text "wrote `refdir'/stata_limreg_interval.dta: " _N " rows"
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close tr
