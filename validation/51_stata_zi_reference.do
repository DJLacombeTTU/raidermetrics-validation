* 51_stata_zi_reference.do
*
* The Stata references for the zero-inflated count models (COUNT_SPEC.md,
* Section 9, Z1, "The validation pipeline", the grid): zip and zinb on
* sim_count's late_payments_zi, each at tight tolerances and polished by the
* ml evaluator ziml (50a_stata_zi_ml.do), for ten cases and the MEM check. It
* runs once: its files are reference files, written without replace, and
* never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\51_stata_zi_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. ziml is defined by validation/50a_stata_zi_ml.do, cntml by
* validation/45a_stata_count_ml.do (which 50a runs).
*
* Reads   validation/data/sim_count.dta
* Writes  validation/output/51_stata_zi_reference.log
*         <refdir>/stata_zi_zip.dta and stata_zi_zinb.dta; <refdir> the folder
*         named by the environment variable RAIDERMETRICS_REF_DIR when it is
*         set, otherwise validation/reference; the log goes to the same folder
*         when RAIDERMETRICS_REF_DIR is set
*
* The model: late_payments_zi (y) on x1, x2 and i.f1 with
* exposure(months_observed), the inflation equation x2 and i.f1, unless
* marked. The cases (all at tolerance(1e-14) ltolerance(1e-14)
* nrtolerance(1e-14)):
*   oim, robust, cluster        logit inflation; vce(oim), vce(robust),
*                               vce(cluster cluster_id)
*   pw_robust, pw_cluster       [pweight = w], vce(robust), vce(cluster)
*   prb_oim, prb_robust         probit inflation; vce(oim), vce(robust)
*   icons_oim                   inflate(_cons); vce(oim)
*   offset_oim                  offset(lnmonths) in place of the exposure; its b
*                               and V asserted equal to oim's within 1e-10
*   same_oim                    x1, x2 and i.f1 in both equations; vce(oim)
*   infonly_oim                 the MEM check (COUNT_SPEC.md, Z1, Choices 3):
*                               x1 and i.f1 in the count equation, x2 and i.f1
*                               in the inflation equation, so x2 is in the
*                               inflation equation only; vce(oim)
* The polish, for each fit: the command at the tight tolerances (r(430)
* accepted when e(b) was posted), then ziml (or cntml for the fits without
* inflation) from its e(b) with the same vce; asserted: the evaluator
* converged (standardized gradient below 1e-10), its ll within 1e-10
* relative of the command's, and its b within 1e-6 relative of the
* command's. The polished b, V and ll are posted into the command's e().
* ll_0 (COUNT_SPEC.md, Z1): the model with the count equation's constant
* only and the same inflation equation, polished the same way; when that fit
* fails (pi -> 0, or no convergence), the constant-only fit without inflation
* (its supremum), and ll_0 is the larger of the two; Stata's own e(ll_0) is
* recorded as ll_0_stata. The fit without inflation: poisson or nbreg on the
* same rows with the count equation, polished by cntml.
*
* Families (column family), for each case:
*   coef     r(table): b, se, z, pvalue, ll, ul, both equations and lnalpha
*   vcov     e(V)
*   fit      N, N_clust, sum_w, ll, ll_0, ll_0_stata, ll_0_source (1 the fit
*            with inflation, 2 the fit without), r2_mcfadden, the model test
*            (LR 2 (ll - ll_0) under oim, else the Wald test of the count
*            equation's slopes), its df and p; unweighted: AIC, BIC and their
*            df (estat ic); ll_plain, and unweighted aic_plain and bic_plain;
*            lr_zi = 2 (ll - ll_plain) and, for icons_oim, lr_zi_p =
*            chi2tail(1, lr_zi) / 2; zeros_obs (the weighted share of y = 0),
*            zeros_zi and zeros_plain (the average predicted Pr(y = 0), by
*            margins); ZINB: alpha by _diparm, and for its unweighted oim
*            cases lr_zinb_zip = 2 (ll_zinb - ll_zip) with the same case's
*            polished ZIP ll and lr_zinb_zip_p = chi2tail(1, .) / 2
*   irr      r(table) of the command with irr, the count equation
*   ame      margins, dydx(*): r(table) and r(V)
*   mem      margins, dydx(*) atmeans: r(table), r(V) and r(at)
*   pm       margins f1: r(table) and r(V)
*   prk      K by the cap rule (weighted shares with weights), the observed
*            shares, and the average predicted Pr(y = k), k < K, by margins,
*            predict(pr(k)), and Pr(y >= K) by margins, predict(pr(K, .))
*   pibar    margins, predict(pr): the average pi and its SE
*   mlcheck  the evaluator against the command
* Long form: family, model, case, term, col, quantity, value, strvalue.
* Term names: the count equation's without the equation, the inflation
* equation's as inflate:<term>, lnalpha as "lnalpha"; base levels kept as
* 1b.f1 with b = 0; margins columns as margins names them.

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
foreach m in zip zinb {
    capture confirm file "`refdir'/stata_zi_`m'.dta"
    if _rc == 0 {
        display as error "`refdir'/stata_zi_`m'.dta exists; reference files are never overwritten"
        exit 602
    }
}

capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/51_stata_zi_reference.log", replace text name(zr)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; reference folder `refdir'"
which zip
which zinb
do validation/50a_stata_zi_ml.do

capture frame drop F_ref
frame create F_ref str8 family str8 model str12 case str40 term str60 col str24 quantity double value str244 strvalue

capture program drop rpost
program define rpost
    args family model case term col quantity value strvalue
    frame post F_ref ("`family'") ("`model'") ("`case'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* A term's name: lnalpha as "lnalpha"; the inflation equation's as
* inflate:<term>; the count equation's without its equation
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "lnalpha") local nm "lnalpha"
    else if ustrregexm("`nm'", "^inflate:(.*)$") local nm = "inflate:" + ustrregexs(1)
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

capture program drop zi_repost
program define zi_repost, eclass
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

* Fit with the command and polish with the evaluator. Arguments: the command
* (zip, zinb, poisson or nbreg), the case (for the mlcheck rows; "" for
* none), the command's options, the evaluator's options, then the varlist
* with weights. Leaves the polished command's e() in place; returns r(ll),
* r(sg).
capture program drop polish
program define polish, rclass
    gettoken cmd 0 : 0
    gettoken case 0 : 0
    gettoken copts 0 : 0
    gettoken mopts 0 : 0
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    capture noisily `cmd' `0', `copts' `TOL' nolog
    local crc = _rc
    assert inlist(`crc', 0, 430)
    confirm matrix e(b)
    local cconv = e(converged)
    local ll0s = e(ll_0)
    tempname BC VC BP VP
    matrix `BC' = e(b)
    matrix `VC' = e(V)
    local llc = e(ll)
    estimates store CMD_FIT
    local ev = cond(inlist("`cmd'", "zip", "zinb"), "ziml", "cntml")
    quietly `ev' `0', `mopts' tolopts(`TOL') from(`BC')
    matrix `BP' = e(b)
    matrix `VP' = e(V)
    local llp = e(ll)
    local conv = e(converged)
    local sg = e(std_gradient)
    local d_b = mreldif(`BP', `BC')
    local d_V = mreldif(`VP', `VC')
    local d_ll = reldif(`llp', `llc')
    display as result "  polish (`cmd' `case'): `ev' converged " `conv' ", polish steps " e(polish_steps) ", standardized gradient " %9.3e `sg' ///
        "; against `cmd': b " %9.3e `d_b' ", V " %9.3e `d_V' ", ll " %9.3e `d_ll'
    assert `conv' == 1 & `d_ll' < 1e-10 & `d_b' < 1e-6
    if "`case'" != "" {
        local mdl = cond("`cmd'" == "zip", "zip", "zinb")
        rpost mlcheck `mdl' `case' "" "" command_rc `crc'
        rpost mlcheck `mdl' `case' "" "" command_converged `cconv'
        rpost mlcheck `mdl' `case' "" "" mreldif_b `d_b'
        rpost mlcheck `mdl' `case' "" "" mreldif_V `d_V'
        rpost mlcheck `mdl' `case' "" "" reldif_ll `d_ll'
        foreach s in converged polish_steps max_gradient std_gradient ic ml_rc ml_converged {
            rpost mlcheck `mdl' `case' "" "" `s' e(`s')
        }
    }
    estimates restore CMD_FIT
    zi_repost `BP' `VP' `llp'
    return scalar ll = `llp'
    return scalar sg = `sg'
    return scalar ll0s = `ll0s'
end

* -------------------------------------------------------------------- data
use "validation/data/sim_count.dta", clear
rename late_payments_zi y
generate double lnmonths = ln(months_observed)
summarize y months_observed x1 x2 w
tabulate f1

foreach model in zip zinb {
    local cmdp = cond("`model'" == "zip", "poisson", "nbreg")
    local cmdm = cond("`model'" == "zip", "poisson", "nb2")
    foreach c in oim robust cluster pw_robust pw_cluster prb_oim prb_robust icons_oim offset_oim same_oim infonly_oim {
        display as text _n "================ `model' `c'"
        local wexp ""
        local wvar ""
        if substr("`c'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wvar "w"
        }
        local vce "vce(oim)"
        if inlist("`c'", "robust", "pw_robust", "prb_robust") local vce "vce(robust)"
        if inlist("`c'", "cluster", "pw_cluster") local vce "vce(cluster cluster_id)"
        local eopt "exposure(months_observed)"
        if "`c'" == "offset_oim" local eopt "offset(lnmonths)"
        local link = cond(substr("`c'", 1, 4) == "prb_", "probit", "logit")
        local lopt = cond("`link'" == "probit", "probit", "")
        local xv "x1 x2 i.f1"
        local zv "x2 i.f1"
        if "`c'" == "icons_oim" local zv "_cons"
        if "`c'" == "same_oim" local zv "x1 x2 i.f1"
        if "`c'" == "infonly_oim" local xv "x1 i.f1"
        local slopes "x1 x2 2.f1 3.f1"
        if "`c'" == "infonly_oim" local slopes "x1 2.f1 3.f1"
        local nsl : word count `slopes'
        * the fit without inflation on the same rows, polished
        polish `cmdp' "" "`eopt' `vce'" "model(`cmdm') `eopt' `vce'" y `xv' `wexp'
        local llpl = r(ll)
        tempname AT
        if "`wexp'" == "" {
            quietly estat ic
            matrix `AT' = r(S)
            local aicpl = `AT'[1,5]
            local bicpl = `AT'[1,6]
        }
        quietly margins, predict(pr(0))
        tempname T
        matrix `T' = r(table)
        local zpl = `T'[1,1]
        * ll_0: the count constant only and the same inflation equation
        local ll0 = .
        local ll0src = .
        capture noisily polish `model' "" "inflate(`zv') `lopt' `eopt' `vce'" "model(`model') link(`link') inflate(`zv') `eopt' `vce'" y `wexp'
        if _rc == 0 {
            local ll0 = r(ll)
            local ll0src = 1
        }
        else display as text "  ll_0 fit with inflation failed (rc " _rc "); the fit without inflation is used"
        polish `cmdp' "" "`eopt' `vce'" "model(`cmdm') `eopt' `vce'" y `wexp'
        if missing(`ll0') | r(ll) > `ll0' {
            local ll0 = r(ll)
            local ll0src = 2
        }
        * the model, polished; its e() holds the polished estimates
        polish `model' `c' "inflate(`zv') `lopt' `eopt' `vce'" "model(`model') link(`link') inflate(`zv') `eopt' `vce'" y `xv' `wexp'
        local ll = r(ll)
        local ll0s = r(ll0s)
        tempname B V MV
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
        rpost fit `model' `c' "" "" N e(N)
        rpost fit `model' `c' "" "" N_clust e(N_clust)
        rpost fit `model' `c' "" "" ll `ll'
        rpost fit `model' `c' "" "" ll_0 `ll0'
        rpost fit `model' `c' "" "" ll_0_source `ll0src'
        rpost fit `model' `c' "" "" ll_0_stata `ll0s'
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
            rpost fit `model' `c' "" "" test_df `nsl'
            local tp = chi2tail(`nsl', `lr')
            rpost fit `model' `c' "" "" test_p `tp'
            rpost fit `model' `c' "" "" test_type . "LR"
        }
        else {
            local tl ""
            foreach s of local slopes {
                local tl "`tl' [y]`s'"
            }
            quietly test `tl'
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
            rpost fit `model' `c' "" "" aic_plain `aicpl'
            rpost fit `model' `c' "" "" bic_plain `bicpl'
        }
        rpost fit `model' `c' "" "" ll_plain `llpl'
        local lrz = 2 * (`ll' - `llpl')
        rpost fit `model' `c' "" "" lr_zi `lrz'
        if "`c'" == "icons_oim" rpost fit `model' `c' "" "" lr_zi_p `=0.5 * chi2tail(1, max(`lrz', 0))'
        if "`model'" == "zip" & "`vce'" == "vce(oim)" & "`wexp'" == "" local LLZIP_`c' = `ll'
        if "`model'" == "zinb" {
            quietly _diparm lnalpha, exp label("alpha")
            foreach s in est se lb ub {
                rpost fit `model' `c' "" "" alpha_`s' r(`s')
            }
            if "`vce'" == "vce(oim)" & "`wexp'" == "" {
                local lra = 2 * (`ll' - `LLZIP_`c'')
                rpost fit `model' `c' "" "" lr_zinb_zip `lra'
                rpost fit `model' `c' "" "" lr_zinb_zip_p `=0.5 * chi2tail(1, max(`lra', 0))'
            }
        }
        display as text "  ll " %21.0g `ll' ", ll_0 " %21.0g `ll0' " (source `ll0src'; Stata's e(ll_0) " %21.0g `ll0s' "), ll without inflation " %21.0g `llpl'
        * IRRs: the count equation's rows of the irr table
        quietly `model', irr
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
        quietly margins, predict(pr)
        matrix `T' = r(table)
        rpost pibar `model' `c' "" "" b `T'[1,1]
        rpost pibar `model' `c' "" "" se `T'[2,1]
        * zeros: observed share, and the average predicted Pr(y = 0)
        tempvar wk
        quietly generate double `wk' = `wv' * (y == 0) if e(sample)
        quietly summarize `wk' if e(sample), meanonly
        rpost fit `model' `c' "" "" zeros_obs `=r(sum) / `W''
        rpost fit `model' `c' "" "" zeros_plain `zpl'
        * the frequency table
        quietly summarize y if e(sample), meanonly
        local ymax = r(max)
        local K = 1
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
            if `k' == 0 rpost fit `model' `c' "" "" zeros_zi `T'[1,1]
        }
    }
}

foreach m in zip zinb {
    frame F_ref {
        preserve
        keep if model == "`m'"
        compress
        save "`refdir'/stata_zi_`m'.dta"
        display as text "wrote `refdir'/stata_zi_`m'.dta: " _N " rows"
        restore
    }
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close zr
