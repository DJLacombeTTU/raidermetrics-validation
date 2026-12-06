* 46_stata_count_reference.do
*
* The Stata references for the count regression analyses (COUNT_SPEC.md,
* Section 4, "The reference grid"): poisson and nbreg (NB2) on sim_count,
* each at tight tolerances and polished by the ml evaluator cntml
* (45a_stata_count_ml.do; COUNT_SPEC.md, Section 4, "The evaluator cntml"),
* for seven cases. It runs once: its files are reference files, written
* without replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\46_stata_count_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. cntml is defined by validation/45a_stata_count_ml.do.
*
* Reads   validation/data/sim_count.dta (written by script 44)
* Writes  validation/output/46_stata_count_reference.log
*         <refdir>/stata_countreg_poisson.dta and stata_countreg_nb2.dta;
*         <refdir> the folder named by the environment variable
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log goes to the same folder when RAIDERMETRICS_REF_DIR is set
*
* The model: late_payments on x1, x2 and i.f1, with exposure(months_observed)
* unless marked. The cases (all at tolerance(1e-14) ltolerance(1e-14)
* nrtolerance(1e-14)):
*   oim         vce(oim)
*   robust      vce(robust)
*   cluster     vce(cluster cluster_id)
*   pw_robust   [pweight = w], vce(robust)
*   pw_cluster  [pweight = w], vce(cluster cluster_id)
*   noexp_oim   vce(oim), no exposure
*   offset_oim  vce(oim), offset(lnmonths) in place of the exposure; its b and
*               V are asserted equal to oim's within 1e-10
* The polish, for each case: the command at the tight tolerances (estimates
* stored; a return code of 430 is accepted when e(b) was posted, since nbreg
* with the intercept only stops so at the maximum), then cntml from its e(b)
* with the same vce; asserted: cntml converged (standardized gradient below
* 1e-10), its ll within 1e-10 relative of the command's, and its b within
* 1e-6 relative (the decision rule) of the command's. The command's return
* code and e(converged) are recorded (mlcheck). The polished b, V and ll are posted into the
* command's e() (program cnt_repost, ereturn repost), so that the IRRs,
* test, margins, estat ic, estat gof and _diparm use them. The intercept-only
* model (ll_0) is fitted and polished the same way, with the case's weights,
* exposure and vce.
*
* Families (column family), for each case:
*   coef     r(table): b, se, z, pvalue, ll, ul (lnalpha included for NB2)
*   vcov     e(V)
*   fit      N, N_clust, sum_w, ll, ll_0, the model test (LR = 2 (ll - ll_0)
*            under oim, else the Wald test of the slopes by test), its df and
*            p, McFadden's r2 = 1 - ll/ll_0; unweighted: AIC, BIC (estat ic)
*            and their df; Poisson unweighted: the deviance and Pearson
*            statistics (estat gof) with df and p; NB2: alpha by _diparm
*            (est, se, lb, ub); NB2 oim and noexp_oim: the LR test of
*            alpha = 0, 2 (ll_nb2 - ll_poisson) with the case's polished
*            Poisson ll, and its boundary p, chi2tail(1, LR) / 2
*   irr      r(table) of the command with irr
*   ame      margins, dydx(*): r(table) and r(V)
*   mem      margins, dydx(*) atmeans: r(table), r(V) and r(at)
*   pm       margins f1: r(table) and r(V)
*   prk      the frequency table (COUNT_SPEC.md, CD5): K by the cap rule
*            (weighted shares with weights), the observed shares, and the
*            average predicted Pr(y = k), k < K, by margins, predict(pr(k)),
*            and Pr(y >= K) by margins, predict(pr(K, .)), with SEs
*   mlcheck  cntml against the command: reldif of b, V and ll, and cntml's
*            converged, polish_steps, max_gradient, std_gradient, ic,
*            cnt_stable
* Long form: family, model, case, term, col, quantity, value (double),
* strvalue. Term names without the equation; lnalpha as "lnalpha"; base
* levels kept as 1b.f1 with b = 0; margins columns as margins names them.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
foreach m in poisson nb2 {
    capture confirm file "`refdir'/stata_countreg_`m'.dta"
    if _rc == 0 {
        display as error "`refdir'/stata_countreg_`m'.dta exists; reference files are never overwritten"
        exit 602
    }
}

capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/46_stata_count_reference.log", replace text name(cr)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; reference folder `refdir'"
which poisson
which nbreg
do validation/45a_stata_count_ml.do

capture frame drop F_ref
frame create F_ref str8 family str8 model str12 case str40 term str60 col str24 quantity double value str244 strvalue

capture program drop rpost
program define rpost
    args family model case term col quantity value strvalue
    frame post F_ref ("`family'") ("`model'") ("`case'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* A term's name without its equation; lnalpha as "lnalpha"
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "lnalpha") local nm "lnalpha"
    else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    return local name "`nm'"
end

* Post the rows of r(table) (the matrix T) and, if V is given, its elements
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

* The polished b, V and ll into the command's e()
capture program drop cnt_repost
program define cnt_repost, eclass
    args bp Vp llp
    tempname b V
    matrix `b' = `bp'
    matrix `V' = `Vp'
    local cn : colfullnames e(b)
    local ncn : word count `cn'
    assert colsof(`b') == `ncn'
    matrix colnames `b' = `cn'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    ereturn repost b = `b' V = `V'
    ereturn scalar ll = `llp'
end

* Fit with the command and polish with cntml. Arguments: the model, the case
* (for the mlcheck rows; "" for none), the command's options, cntml's
* options, then the varlist with weights. Leaves the polished command's e()
* in place and returns r(ll), r(sg).
capture program drop polish
program define polish, rclass
    gettoken model 0 : 0
    gettoken case 0 : 0
    gettoken copts 0 : 0
    gettoken mopts 0 : 0
    local cmd = cond("`model'" == "poisson", "poisson", "nbreg")
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    capture noisily `cmd' `0', `copts' `TOL' nolog
    local crc = _rc
    * nbreg with the intercept only can stop with r(430) at the maximum at
    * these tolerances (script 45, no_pred); accepted when it posted e(b),
    * since cntml must then agree with it
    assert inlist(`crc', 0, 430)
    confirm matrix e(b)
    local cconv = e(converged)
    tempname BC VC BP VP
    matrix `BC' = e(b)
    matrix `VC' = e(V)
    local llc = e(ll)
    estimates store CMD_FIT
    quietly cntml `0', model(`model') `mopts' tolopts(`TOL') from(`BC')
    matrix `BP' = e(b)
    matrix `VP' = e(V)
    local llp = e(ll)
    local conv = e(converged)
    local sg = e(std_gradient)
    local d_b = mreldif(`BP', `BC')
    local d_V = mreldif(`VP', `VC')
    local d_ll = reldif(`llp', `llc')
    display as result "  polish (`model' `case'): cntml converged " `conv' ", polish steps " e(polish_steps) ", standardized gradient " %9.3e `sg' ///
        "; against `cmd': b " %9.3e `d_b' ", V " %9.3e `d_V' ", ll " %9.3e `d_ll'
    assert `conv' == 1 & `d_ll' < 1e-10 & `d_b' < 1e-6
    if "`case'" != "" {
        rpost mlcheck `model' `case' "" "" command_rc `crc'
        rpost mlcheck `model' `case' "" "" command_converged `cconv'
        rpost mlcheck `model' `case' "" "" mreldif_b `d_b'
        rpost mlcheck `model' `case' "" "" mreldif_V `d_V'
        rpost mlcheck `model' `case' "" "" reldif_ll `d_ll'
        foreach s in converged polish_steps max_gradient std_gradient ic cnt_stable ml_rc ml_converged {
            rpost mlcheck `model' `case' "" "" `s' e(`s')
        }
    }
    estimates restore CMD_FIT
    cnt_repost `BP' `VP' `llp'
    return scalar ll = `llp'
    return scalar sg = `sg'
end

* -------------------------------------------------------------------- data
use "validation/data/sim_count.dta", clear
rename late_payments y
generate double lnmonths = ln(months_observed)
summarize y months_observed x1 x2 w
tabulate f1

foreach model in poisson nb2 {
    local cmd = cond("`model'" == "poisson", "poisson", "nbreg")
    foreach c in oim robust cluster pw_robust pw_cluster noexp_oim offset_oim {
        display as text _n "================ `model' `c'"
        local wexp ""
        local wvar ""
        if substr("`c'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wvar "w"
        }
        local vce "vce(oim)"
        if inlist("`c'", "robust", "pw_robust") local vce "vce(robust)"
        if inlist("`c'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
        local eopt "exposure(months_observed)"
        if "`c'" == "noexp_oim" local eopt ""
        if "`c'" == "offset_oim" local eopt "offset(lnmonths)"
        * the intercept-only model, polished
        polish `model' "" "`eopt' `vce'" "`eopt' `vce'" y `wexp'
        local ll0 = r(ll)
        * the model, polished; its e() holds the polished estimates
        polish `model' `c' "`eopt' `vce'" "`eopt' `vce'" y x1 x2 i.f1 `wexp'
        local ll = r(ll)
        tempname B V T MV AT
        matrix `B' = e(b)
        matrix `V' = e(V)
        quietly ereturn display
        matrix `T' = r(table)
        post_rt coef `model' `c' `T'
        post_rt vcov `model' `c' `T' `V'
        if "`c'" == "oim" {
            matrix B_OIM_`model' = e(b)
            matrix V_OIM_`model' = e(V)
        }
        if "`c'" == "offset_oim" {
            local d1 = mreldif(e(b), B_OIM_`model')
            local d2 = mreldif(e(V), V_OIM_`model')
            display as result "CHECK offset(ln months) against exposure(months): b " %9.3e `d1' ", V " %9.3e `d2'
            assert `d1' < 1e-10 & `d2' < 1e-10
            rpost fit `model' `c' "" "" mreldif_b_exposure `d1'
            rpost fit `model' `c' "" "" mreldif_V_exposure `d2'
        }
        * fit
        rpost fit `model' `c' "" "" N e(N)
        rpost fit `model' `c' "" "" N_clust e(N_clust)
        rpost fit `model' `c' "" "" ll `ll'
        rpost fit `model' `c' "" "" ll_0 `ll0'
        rpost fit `model' `c' "" "" r2_mcfadden `=1 - `ll' / `ll0''
        foreach s in vce vcetype crittype {
            rpost fit `model' `c' "" "" `s' . "`e(`s')'"
        }
        tempvar wv
        if "`wvar'" != "" quietly generate double `wv' = w if e(sample)
        else quietly generate double `wv' = 1 if e(sample)
        quietly summarize `wv' if e(sample), meanonly
        local W = r(sum)
        rpost fit `model' `c' "" "" sum_w `W'
        if "`vce'" == "vce(oim)" {
            local lr = 2 * (`ll' - `ll0')
            rpost fit `model' `c' "" "" test_chi2 `lr'
            rpost fit `model' `c' "" "" test_df 4
            rpost fit `model' `c' "" "" test_p chi2tail(4,`lr')
            rpost fit `model' `c' "" "" test_type . "LR"
        }
        else {
            quietly test x1 x2 2.f1 3.f1
            rpost fit `model' `c' "" "" test_chi2 r(chi2)
            rpost fit `model' `c' "" "" test_df r(df)
            rpost fit `model' `c' "" "" test_p r(p)
            rpost fit `model' `c' "" "" test_type . "Wald"
        }
        if "`wexp'" == "" {
            quietly estat ic
            matrix `AT' = r(S)
            rpost fit `model' `c' "" "" aic `AT'[1,5]
            rpost fit `model' `c' "" "" bic `AT'[1,6]
            rpost fit `model' `c' "" "" ic_df `AT'[1,4]
            if "`model'" == "poisson" {
                quietly estat gof
                foreach s in chi2_d p_d chi2_p p_p df {
                    rpost fit `model' `c' "" "" gof_`s' r(`s')
                }
            }
        }
        if "`model'" == "poisson" & "`vce'" == "vce(oim)" local LLP_`c' = `ll'
        if "`model'" == "nb2" {
            quietly _diparm lnalpha, exp label("alpha")
            foreach s in est se lb ub {
                rpost fit `model' `c' "" "" alpha_`s' r(`s')
            }
            if "`vce'" == "vce(oim)" & "`wexp'" == "" {
                local lra = 2 * (`ll' - `LLP_`c'')
                rpost fit `model' `c' "" "" lr_alpha `lra'
                rpost fit `model' `c' "" "" lr_alpha_p `=0.5 * chi2tail(1, `lra')'
                display as text "  LR test of alpha = 0: " %12.6f `lra' ", boundary p " %9.3e 0.5 * chi2tail(1, `lra')
            }
        }
        display as text "  ll " %21.0g `ll' ", ll_0 " %21.0g `ll0' ", McFadden R2 " %12.10f 1 - `ll' / `ll0'
        * IRRs
        quietly `cmd', irr
        matrix `T' = r(table)
        post_rt irr `model' `c' `T'
        * margins
        quietly margins, dydx(*)
        matrix `T' = r(table)
        matrix `MV' = r(V)
        post_rt ame `model' `c' `T' `MV'
        quietly margins, dydx(*) atmeans
        matrix `T' = r(table)
        matrix `MV' = r(V)
        * r(at) first: post_rt calls canon, an r-class program, which clears r()
        matrix `AT' = r(at)
        post_rt mem `model' `c' `T' `MV'
        local atn : colnames `AT'
        forvalues j = 1/`=colsof(`AT')' {
            local a : word `j' of `atn'
            rpost mem `model' `c' "`a'" "" at `AT'[1,`j']
        }
        quietly margins f1
        matrix `T' = r(table)
        matrix `MV' = r(V)
        post_rt pm `model' `c' `T' `MV'
        * the frequency table: K by the cap rule on the estimation sample
        quietly summarize y if e(sample), meanonly
        local ymax = r(max)
        local K = 1
        tempvar wk
        quietly generate double `wk' = .
        while 1 {
            quietly replace `wk' = `wv' * (y >= `K') if e(sample)
            quietly summarize `wk' if e(sample), meanonly
            if r(sum) / `W' <= 0.05 continue, break
            local ++K
        }
        local K = max(1, min(`K', `ymax', 20))
        rpost prk `model' `c' "" "" K `K'
        forvalues k = 0/`K' {
            if `k' < `K' quietly replace `wk' = `wv' * (y == `k') if e(sample)
            else quietly replace `wk' = `wv' * (y >= `k') if e(sample)
            quietly summarize `wk' if e(sample), meanonly
            local lab = cond(`k' < `K', "`k'", "`k'+")
            rpost prk `model' `c' "`lab'" "" observed `=r(sum) / `W''
            if `k' < `K' quietly margins, predict(pr(`k'))
            else quietly margins, predict(pr(`k', .))
            matrix `T' = r(table)
            rpost prk `model' `c' "`lab'" "" b `T'[1,1]
            rpost prk `model' `c' "`lab'" "" se `T'[2,1]
        }
    }
}

foreach m in poisson nb2 {
    frame F_ref {
        preserve
        keep if model == "`m'"
        compress
        save "`refdir'/stata_countreg_`m'.dta"
        display as text "wrote `refdir'/stata_countreg_`m'.dta: " _N " rows"
        restore
    }
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close cr
