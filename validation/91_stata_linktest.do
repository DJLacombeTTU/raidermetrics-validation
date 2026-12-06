* 91_stata_linktest.do
*
* The Stata references for the link test of the other families
* (DIAGNOSTICS_SPEC.md, Section 4.6; pipeline 91), and Poisson's goodness of
* fit on a non-integer outcome (Section 2.3, Q-P1). It runs once: its file is
* a reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\91_stata_linktest.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do (the
* truncated likelihood's polish, as pipeline 82's); shared programs:
* validation/terms_stata_lib.do (the long form).
*
* Reads   validation/data/sim_fractional.dta, sim_count.dta, sim_tobit.dta,
*         sim_truncated.dta, sim_ordinal.dta, sim_terms_count.dta (committed)
* Writes  <refdir>/stata_diag_linktest.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 91_stata_linktest.log, to validation/output, or to the same
*         folder when RAIDERMETRICS_REF_DIR is set
*
* The link test (V1-F, V1-G): _hat = predict, xb of the fit (with the offset,
* when the model has an exposure), _hatsq = _hat^2, and the refit of the same
* command on _hat and _hatsq with the case's vce() and weights and the
* model's limits, and no exposure: what linktest runs when those options are
* typed, written out (linktest refuses fracreg and intreg, Q-K1). Every fit
* at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) (rule 5 from
* 1.1.0), except truncated regression's: truncreg does not converge there
* (r(430), Section 10.1), so it runs at tolerance(1e-10) ltolerance(1e-12)
* nrtolerance(1e-10) (r(430) accepted there too, as in 82: under probability
* weights it does not converge at those either) and its estimate starts limml
* (57a, pipeline 82's method) at the tight tolerances; the largest element of limml's gradient
* must be below 1e-8, or the do-file stops (Section 11.2's convergence plan).
* limml's standardized gradient and its log likelihood against truncreg's are
* displayed. The design columns are named double variables (x1 x2 f1_2 f1_3);
* each case reloads its data (Section 11.2).
* Models (family linktest, spec bundled; cases oim, robust, cluster
* (cluster_id), pw ([pw = w], robust); fractional regression without oim):
*   fracreg_logit, fracreg_probit  stock_share (sim_fractional)
*   poisson, nb2                   late_payments, exposure(months_observed)
*                                  (sim_count)
*   tobit                          contrib_pct, ll(0) ul(15) (sim_tobit)
*   truncated                      assets_k, ll(250) (sim_truncated)
*   interval                       contrib_lo contrib_hi (sim_tobit)
*   ologit, oprobit                y_ord (sim_ordinal)
* Block link: terms _hat, _hatsq: b, se, stat (z), p.
* Poisson's goodness of fit (family count, model poisson, spec nonint, case
* oim): estat gof after poisson ynonint x1 x2 f1_2 f1_3 (sim_terms_count):
* block gof, chi2_d, p_d, chi2_p, p_p, df.
* No random numbers are drawn here.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_diag_linktest.dta"
if _rc == 0 {
    display as error "`refdir'/stata_diag_linktest.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/91_stata_linktest.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'"
do validation/57a_stata_tobit_ml.do
include validation/terms_stata_lib.do
* the models fracreg_logit and fracreg_probit are longer than the frame's
* str12 model: widened here, as 85 widens family
frame T: recast str16 model
global T_FAM linktest
global T_SPEC bundled
global TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

capture program drop dprep
program define dprep
    args file
    use "`file'", clear
    gen double f1_2 = (f1 == 2)
    gen double f1_3 = (f1 == 3)
end
capture program drop dpost
program define dpost
    foreach t in _hat _hatsq {
        tp link "" "`t'" "" b _b[`t']
        tp link "" "`t'" "" se _se[`t']
        tp link "" "`t'" "" stat `=_b[`t'] / _se[`t']'
        tp link "" "`t'" "" p `=2 * normal(-abs(_b[`t'] / _se[`t']))'
    }
end
* the vce() and weight of a case
capture program drop dcase
program define dcase, rclass
    args c
    return local vce = cond("`c'" == "oim", "", cond("`c'" == "cluster", "vce(cluster cluster_id)", "vce(robust)"))
    return local wt = cond("`c'" == "pw", "[pw = w]", "")
end

* the commands that refit as they fit: cmd lhs, the model's options (limits,
* exposure for the fit only), the case
capture program drop dgen
program define dgen
    args model cmd lhs fitopts c
    global T_MODEL `model'
    global T_CASE `c'
    dcase `c'
    local vce "`r(vce)'"
    local wt "`r(wt)'"
    local refopts : subinstr local fitopts "exposure(months_observed)" "", all
    quietly `cmd' `lhs' x1 x2 f1_2 f1_3 `wt', `fitopts' `vce' $TOL
    if !e(converged) error 430
    quietly predict double _hat, xb
    quietly gen double _hatsq = _hat^2
    quietly `cmd' `lhs' _hat _hatsq `wt', `refopts' `vce' $TOL
    if !e(converged) error 430
    dpost
end

* truncated regression: truncreg's estimate polished by limml (pipeline 82;
* Section 11.2's convergence plan)
capture program drop dtrunc
program define dtrunc
    args c
    global T_MODEL truncated
    global T_CASE `c'
    dcase `c'
    local vce "`r(vce)'"
    local wt "`r(wt)'"
    quietly gen double ta = 250
    quietly gen double tb = .
    foreach step in fit refit {
        local rhs = cond("`step'" == "fit", "x1 x2 f1_2 f1_3", "_hat _hatsq")
        * r(430) accepted: truncreg only gives limml's start (82's rule); the
        * judgment is limml's gradient below
        capture noisily truncreg assets_k `rhs' `wt', ll(250) `vce' tolerance(1e-10) ltolerance(1e-12) nrtolerance(1e-10)
        if !inlist(_rc, 0, 430) error _rc
        tempname BC
        matrix `BC' = e(b)
        local cll = e(ll)
        local p = colsof(`BC')
        matrix `BC'[1, `p'] = ln(`BC'[1, `p'])
        quietly limml assets_k `rhs' `wt', lo(assets_k) hi(assets_k) ta(ta) tb(tb) `vce' tolopts($TOL) from(`BC')
        display as result "  limml (`c', `step'): largest gradient element " %9.3e e(max_gradient) ", converged " e(converged) ", standardized gradient " %9.3e e(std_gradient) ", ll against truncreg " %9.3e reldif(e(ll), `cll')
        assert e(max_gradient) < 1e-8
        if "`step'" == "fit" {
            tempname BL
            matrix `BL' = e(b)
            quietly matrix score double _hat = `BL', equation(#1)
            quietly gen double _hatsq = _hat^2
        }
    }
    dpost
end

foreach link in logit probit {
    foreach c in robust cluster pw {
        dprep "validation/data/sim_fractional.dta"
        dgen fracreg_`link' "fracreg `link'" stock_share "" `c'
    }
}
foreach m in poisson nbreg {
    local model = cond("`m'" == "nbreg", "nb2", "poisson")
    foreach c in oim robust cluster pw {
        dprep "validation/data/sim_count.dta"
        dgen `model' `m' late_payments "exposure(months_observed)" `c'
    }
}
foreach c in oim robust cluster pw {
    dprep "validation/data/sim_tobit.dta"
    dgen tobit tobit contrib_pct "ll(0) ul(15)" `c'
    dprep "validation/data/sim_tobit.dta"
    dgen interval intreg "contrib_lo contrib_hi" "" `c'
    dprep "validation/data/sim_truncated.dta"
    dtrunc `c'
    foreach m in ologit oprobit {
        dprep "validation/data/sim_ordinal.dta"
        dgen `m' `m' y_ord "" `c'
    }
}

* Poisson's goodness of fit on a non-integer outcome
global T_FAM count
global T_MODEL poisson
global T_SPEC nonint
global T_CASE oim
dprep "validation/data/sim_terms_count.dta"
quietly poisson ynonint x1 x2 f1_2 f1_3, $TOL
quietly estat gof
foreach s in chi2_d p_d chi2_p p_p df {
    tp gof "" "" "" `s' r(`s')
}

tsave "`refdir'/stata_diag_linktest.dta"
log close ref
