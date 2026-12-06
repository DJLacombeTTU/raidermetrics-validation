* 39_stata_fractional_reference.do
*
* The Stata references for the fractional regression analysis
* (FRACTIONAL_SPEC.md, Section 4, "The reference grid"): fracreg logit and
* fracreg probit on sim_fractional, each at tight tolerances, for five SE
* cases: model-based, robust, clustered, weighted robust and weighted
* clustered. It runs once: its files are reference files, written without
* replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\39_stata_fractional_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. fracml (the ml evaluator, FD3) is defined by
* validation/38a_stata_fractional_ml.do.
*
* Reads   validation/data/sim_fractional.dta (written by script 37)
* Writes  validation/output/39_stata_fractional_reference.log
*         <refdir>/stata_fracreg_<family>.dta for the families coef, vcov,
*         fit, or, ame, mem, pm and mlcheck; <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log goes to the same folder
*         when RAIDERMETRICS_REF_DIR is set
*
* The cases (all with tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)):
*   oim         fracreg's e(V_modelbased), reposted as e(V) (program
*               fr_repost_mb), so that test, the odds ratios and margins use
*               it; asserted equal to glm, family(binomial) link()'s default
*               OIM variance within 1e-10 (and glm's coefficients fracreg's)
*   robust      vce(robust)
*   cluster     vce(cluster cluster_id)
*   pw_robust   [pweight = w], vce(robust)
*   pw_cluster  [pweight = w], vce(cluster cluster_id)
* For each: coef (r(table): b, se, z, pvalue, ll, ul), vcov (e(V)), fit (N,
* N_clust, ll, e(ll_0), the closed-form ll_0, the Wald model test by test of
* the slopes, e(chi2) where fracreg reports one, ll_sat, the deviance
* D = 2 (ll_sat - ll), D0 = 2 (ll_sat - ll_0), the deviance R2 1 - D/D0, and
* glm's e(deviance) for the model and for the intercept-only model, both
* with the case's weights; converged, ic, rank), or (logit: fracreg, or),
* ame (margins, dydx(*)), mem (margins, dydx(*) atmeans, with r(at)) and pm
* (margins f1), each with r(table)'s b, se, pvalue, ll, ul and r(V); and
* mlcheck: fracml's coefficients, V and ll against fracreg's, which must
* agree within 1e-10 relative (asserted).
*
* Each file: long form, the columns family, link, case, term, col, quantity,
* value (double) and strvalue. Term names: x1, x2, 2.f1, 3.f1, _cons (no
* equation, base levels as 1b.f1 kept with b = 0); margins columns as margins
* names them (x1, 2.f1, 1bn.f1, ...).

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local families "coef vcov fit or ame mem pm mlcheck"
local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
foreach f of local families {
    capture confirm file "`refdir'/stata_fracreg_`f'.dta"
    if _rc == 0 {
        display as error "`refdir'/stata_fracreg_`f'.dta exists; reference files are never overwritten"
        exit 602
    }
}

capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/39_stata_fractional_reference.log", replace text name(fr)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; reference folder `refdir'"
which fracreg
which _fractional_estimates
which glm
do validation/38a_stata_fractional_ml.do

capture frame drop F_ref
frame create F_ref str8 family str8 link str12 case str40 term str60 col str24 quantity double value str244 strvalue

capture program drop rpost
program define rpost
    args family link case term col quantity value strvalue
    frame post F_ref ("`family'") ("`link'") ("`case'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* A term's name without its equation
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    return local name "`nm'"
end

* Post the rows of r(table) (the matrix T) and, if V is given, its elements
capture program drop post_rt
program define post_rt
    args family link case T V
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            rpost `family' `link' `case' "`r(name)'" "" `q' `T'[`i',`j']
        }
    }
    if "`V'" != "" {
        forvalues i = 1/`k' {
            forvalues j = 1/`k' {
                local ti : word `i' of `names'
                local tj : word `j' of `names'
                canon `ti'
                local ni "`r(name)'"
                canon `tj'
                rpost `family' `link' `case' "`ni'" "`r(name)'" V `V'[`i',`j']
            }
        }
    }
end

* fracreg's model-based variance as e(V)
capture program drop fr_repost_mb
program define fr_repost_mb, eclass
    tempname VM
    matrix `VM' = e(V_modelbased)
    ereturn repost V = `VM'
    ereturn local vce "oim"
    ereturn local vcetype "OIM"
end

* -------------------------------------------------------------------- data
use "validation/data/sim_fractional.dta", clear
summarize stock_share x1 x2 w
tabulate f1
generate double lsat_i = cond(stock_share > 0, stock_share * ln(stock_share), 0) + ///
    cond(stock_share < 1, (1 - stock_share) * ln(1 - stock_share), 0)
generate byte one = 1

foreach link in logit probit {
    foreach c in oim robust cluster pw_robust pw_cluster {
        display as text _n "================ `link' `c'"
        local wexp ""
        local wvar "one"
        if substr("`c'", 1, 3) == "pw_" {
            local wexp "[pweight = w]"
            local wvar "w"
        }
        local vce = cond(strpos("`c'", "cluster"), "vce(cluster cluster_id)", "vce(robust)")
        local mlvce = cond("`c'" == "oim", "vce(oim)", "`vce'")
        * glm, for the model-based check and the deviances
        quietly glm stock_share x1 x2 i.f1 `wexp', family(binomial) link(`link') `TOL'
        tempname BG VG
        matrix `BG' = e(b)
        matrix `VG' = e(V)
        local dev_glm = e(deviance)
        quietly glm stock_share `wexp', family(binomial) link(`link') `TOL'
        local dev0_glm = e(deviance)
        * fracreg
        fracreg `link' stock_share x1 x2 i.f1 `wexp', `vce' `TOL'
        assert e(converged) == 1
        if "`c'" == "oim" {
            fr_repost_mb
            local d_b = mreldif(e(b), `BG')
            local d_V = mreldif(e(V), `VG')
            tempname SG SF
            mata: st_numscalar("D_SE", max(abs(sqrt(diagonal(st_matrix("e(V)"))) :/ sqrt(diagonal(st_matrix("`VG'"))) :- 1)))
            display as result "CHECK oim: e(V_modelbased) against glm's OIM e(V): mreldif " %9.3e `d_V' "; SEs " %9.3e scalar(D_SE) "; b " %9.3e `d_b'
            assert `d_V' < 1e-10 & `d_b' < 1e-10 & scalar(D_SE) < 1e-10
            rpost fit `link' `c' "" "" mreldif_V_glm `d_V'
            rpost fit `link' `c' "" "" maxrel_se_glm scalar(D_SE)
            rpost fit `link' `c' "" "" mreldif_b_glm `d_b'
        }
        tempname B V T
        matrix `B' = e(b)
        matrix `V' = e(V)
        local ll = e(ll)
        quietly ereturn display
        matrix `T' = r(table)
        post_rt coef `link' `c' `T'
        local names : colfullnames `V'
        forvalues i = 1/`=colsof(`V')' {
            forvalues j = 1/`=colsof(`V')' {
                local ti : word `i' of `names'
                local tj : word `j' of `names'
                canon `ti'
                local ni "`r(name)'"
                canon `tj'
                rpost vcov `link' `c' "`ni'" "`r(name)'" V `V'[`i',`j']
            }
        }
        * fit
        foreach s in N N_clust ll ll_0 chi2 df_m p converged ic rank {
            rpost fit `link' `c' "" "" `s' e(`s')
        }
        foreach s in vce vcetype chi2type crittype {
            rpost fit `link' `c' "" "" `s' . "`e(`s')'"
        }
        tempvar wy wl
        quietly generate double `wy' = `wvar' * stock_share if e(sample)
        quietly generate double `wl' = `wvar' * lsat_i if e(sample)
        quietly summarize `wvar' if e(sample), meanonly
        local W = r(sum)
        quietly summarize `wy' if e(sample), meanonly
        local yb = r(sum) / `W'
        quietly summarize `wl' if e(sample), meanonly
        local llsat = r(sum)
        local ll0c = `W' * (`yb' * ln(`yb') + (1 - `yb') * ln(1 - `yb'))
        local D = 2 * (`llsat' - `ll')
        local D0 = 2 * (`llsat' - `ll0c')
        rpost fit `link' `c' "" "" ll_0_closed `ll0c'
        rpost fit `link' `c' "" "" ll_sat `llsat'
        rpost fit `link' `c' "" "" deviance `D'
        rpost fit `link' `c' "" "" deviance_0 `D0'
        rpost fit `link' `c' "" "" r2_dev `=1 - `D' / `D0''
        rpost fit `link' `c' "" "" deviance_glm `dev_glm'
        rpost fit `link' `c' "" "" deviance_0_glm `dev0_glm'
        rpost fit `link' `c' "" "" sum_w `W'
        display as text "  ll " %21.0g `ll' ", ll_0 " %21.0g `ll0c' " (e(ll_0) " %21.0g e(ll_0) "), ll_sat " %21.0g `llsat' ///
            "; D " %21.0g `D' " (glm " %21.0g `dev_glm' "), D0 " %21.0g `D0' " (glm " %21.0g `dev0_glm' "); deviance R2 " %12.10f 1 - `D' / `D0'
        quietly test x1 x2 2.f1 3.f1
        rpost fit `link' `c' "" "" wald_chi2 r(chi2)
        rpost fit `link' `c' "" "" wald_df r(df)
        rpost fit `link' `c' "" "" wald_p r(p)
        display as text "  Wald chi2(" r(df) ") = " %21.0g r(chi2) "; e(chi2) = " %21.0g e(chi2)
        * odds ratios
        if "`link'" == "logit" {
            quietly fracreg, or
            matrix `T' = r(table)
            post_rt or `link' `c' `T'
        }
        * margins
        quietly margins, dydx(*)
        matrix `T' = r(table)
        tempname MV
        matrix `MV' = r(V)
        post_rt ame `link' `c' `T' `MV'
        quietly margins, dydx(*) atmeans
        matrix `T' = r(table)
        matrix `MV' = r(V)
        * r(at) first: post_rt calls canon, an r-class program, which clears r()
        tempname AT
        matrix `AT' = r(at)
        post_rt mem `link' `c' `T' `MV'
        local atn : colnames `AT'
        forvalues j = 1/`=colsof(`AT')' {
            local a : word `j' of `atn'
            rpost mem `link' `c' "`a'" "" at `AT'[1,`j']
        }
        quietly margins f1
        matrix `T' = r(table)
        matrix `MV' = r(V)
        post_rt pm `link' `c' `T' `MV'
        * the evaluator against fracreg (FD3)
        quietly fracml stock_share x1 x2 i.f1 `wexp', link(`link') `mlvce' tolopts(`TOL')
        local m_b = mreldif(e(b), `B')
        local m_V = mreldif(e(V), `V')
        local m_ll = reldif(e(ll), `ll')
        display as result "CHECK fracml against fracreg: b " %9.3e `m_b' ", V " %9.3e `m_V' ", ll " %9.3e `m_ll' ///
            "; fracml converged " e(converged) ", polish steps " e(polish_steps) ", max gradient " %9.3e e(max_gradient) ", standardized " %9.3e e(std_gradient)
        assert `m_b' < 1e-10 & `m_V' < 1e-10 & `m_ll' < 1e-10 & e(converged) == 1
        rpost mlcheck `link' `c' "" "" mreldif_b `m_b'
        rpost mlcheck `link' `c' "" "" mreldif_V `m_V'
        rpost mlcheck `link' `c' "" "" reldif_ll `m_ll'
        foreach s in converged polish_steps max_gradient std_gradient ic {
            rpost mlcheck `link' `c' "" "" `s' e(`s')
        }
    }
}

foreach f of local families {
    frame F_ref {
        preserve
        keep if family == "`f'"
        compress
        save "`refdir'/stata_fracreg_`f'.dta"
        display as text "wrote `refdir'/stata_fracreg_`f'.dta: " _N " rows"
        restore
    }
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close fr
