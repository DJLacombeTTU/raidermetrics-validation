* 70_stata_panel_reference.do
*
* The Stata references for the Panel Regression analysis (PANEL_SPEC.md,
* Section 4, "The reference grid"): 25 cases on each of sim_panel and
* sim_panel_unbal, the specification tests, and the panel summaries. It runs
* once: its file is a reference file, written without replace and never
* modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\70_stata_panel_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none (regress, xtreg with fe, re sa, cre sa and be, hausman,
* xttest0 and test are Stata's own).
*
* Reads   validation/data/sim_panel.dta and sim_panel_unbal.dta (script 68),
*         or those in the folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/70_stata_panel_reference.log
*         <refdir>/stata_panel.dta; <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log goes to the same folder when
*         RAIDERMETRICS_REF_DIR is set
*
* The model: savings_pct on income_k, debt_ratio, educ_yrs, i.employment and
* i.region (fixed effects and first differences: on the time-varying
* income_k, debt_ratio and i.employment only, as the module omits the rest).
* Two-way cases add i.year. "pw": [pweight = hh_weight] with clustered SEs.
* Clustered: vce(cluster household). Random effects always with sa
* (PANEL_SPEC.md, PD3 as settled). The cases (data b = sim_panel, u =
* sim_panel_unbal):
*   pool_model pool_cluster pool_pw pool2_cluster pool2_pw     regress
*   fe_model fe_cluster fe_pw fe2_model fe2_cluster fe2_pw      xtreg, fe
*   re_model re_cluster re2_model re2_cluster                   xtreg, re sa
*   cre_model cre_cluster cre2_model cre2_cluster               xtreg, cre sa
*   be_model                                                    xtreg, be
*   fd_model fd_cluster fd_pw fd2_cluster fd2_pw                regress on D.;
*               the employment dummies emp2, emp3 differenced by hand
*               (D.i.employment is not allowed); i.year in levels
* Families (column family):
*   coef      r(table): b, se, t or z, pvalue, ll, ul, df (terms as e(b)'s,
*             the equation dropped; CRE's xt_means:x as mean:x)
*   vcov      e(V)
*   fit       N, N_g, N_clust, g_min, g_avg, g_max, df_m, df_b, df_r, F, chi2,
*             p, r2, r2_w, r2_b, r2_o, rss, rmse, sigma_u, sigma_e, rho, corr,
*             theta (balanced), thta_min, thta_50, thta_max (unbalanced),
*             F_f, p_f, df_a, chi2_mundlak, df_mundlak, p_mundlak, Tbar,
*             wtype, vce, model
*   test      re_model / re2_model: xttest0's lm and p; hausman fe re,
*             sigmamore: chi2, df (r(df)), p, rank. re_cluster /
*             re2_cluster: the robust Hausman test by its auxiliary
*             regression (PANEL_SPEC.md, Section 1, "The tests"): theta_i =
*             1 - sigma_e / sqrt(T_i sigma_u^2 + sigma_e^2) from the case's
*             xtreg, re sa; y and every design column (the intercept 1 -
*             theta_i) quasi-demeaned, the time-varying columns' deviations
*             from their unit means added; regress ..., nocons
*             vce(cluster household); test of the deviations: hr_chi2 =
*             r(F) r(df), hr_df = r(df), hr_p = chi2tail(r(df), hr_chi2)
*   behavior  hausman fe re plain and sigmaless (chi2, df); xtreg, re without
*             sa: sigma_u, sigma_e (README: the default differs on unbalanced
*             panels)
*   panel     units, N, T_min, T_mean, T_max, units with a gap, singleton
*             units (the period is 1 in both panels)
* No random numbers are drawn.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
local datadir "validation/data"
if "`refdir'" != "" {
    local logdir = subinstr("`refdir'", "\", "/", .)
    local datadir "`logdir'"
}
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
capture confirm file "`refdir'/stata_panel.dta"
if _rc == 0 {
    display as error "`refdir'/stata_panel.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/70_stata_panel_reference.log", replace text name(pr)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "data folder `datadir'; reference folder `refdir'"
which xtreg
which xtreg_re
which xtreg_cre
which hausman
which xttest0

capture frame drop F_ref
frame create F_ref str12 family str4 data str16 case str48 term str48 col str24 quantity double value str244 strvalue

capture program drop rpost
program define rpost
    args family data case term col quantity value strvalue
    frame post F_ref ("`family'") ("`data'") ("`case'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* A term's name: the equation dropped, CRE's means as mean:<name>
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "^xt_means:(.*)$") local nm = "mean:" + ustrregexs(1)
    else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    return local name "`nm'"
end

capture program drop postfit
program define postfit
    args data case
    tempname T V b
    matrix `T' = r(table)
    matrix `V' = e(V)
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se t z pvalue ll ul df {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            rpost coef `data' `case' "`r(name)'" "" `q' `T'[`i',`j']
        }
    }
    local names : colfullnames `V'
    local k = colsof(`V')
    forvalues i = 1/`k' {
        local ti : word `i' of `names'
        canon `ti'
        local ni "`r(name)'"
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            rpost vcov `data' `case' "`ni'" "`r(name)'" V `V'[`i',`j']
        }
    }
    foreach s in N N_g N_clust g_min g_avg g_max df_m df_b df_r F chi2 p r2 r2_w r2_b r2_o rss rmse sigma_u sigma_e rho corr theta thta_min thta_50 thta_max F_f p_f df_a chi2_mundlak df_mundlak p_mundlak Tbar {
        capture confirm scalar e(`s')
        if !_rc rpost fit `data' `case' "" "" `s' e(`s')
    }
    foreach s in wtype vce model cmd {
        rpost fit `data' `case' "" "" `s' . "`e(`s')'"
    }
end

* The robust Hausman test by its auxiliary regression, after xtreg, re sa on
* the numeric design `xs' (no factor notation); `tv' the time-varying columns
capture program drop hrobust
program define hrobust
    args data case xs tv
    tempvar Ti th
    local su = e(sigma_u)
    local se = e(sigma_e)
    quietly bysort household: generate double `Ti' = _N
    quietly generate double `th' = 1 - `se' / sqrt(`Ti' * `su'^2 + `se'^2)
    local qs ""
    foreach v in savings_pct `xs' {
        tempvar m q
        quietly by household: egen double `m' = mean(`v')
        quietly generate double q_`v' = `v' - `th' * `m'
        if "`v'" != "savings_pct" local qs "`qs' q_`v'"
        local wv : list v in tv
        if `wv' quietly generate double w_`v' = `v' - `m'
    }
    quietly generate double q_cons = 1 - `th'
    local ws ""
    foreach v of local tv {
        local ws "`ws' w_`v'"
    }
    quietly regress q_savings_pct `qs' q_cons `ws', nocons vce(cluster household)
    quietly test `ws'
    * r() is copied before anything else runs: frame post clears it
    local hF = r(F)
    local hdf = r(df)
    local chi = `hF' * `hdf'
    local hp = chi2tail(`hdf', `chi')
    rpost test `data' `case' "" "" hr_chi2 `chi'
    rpost test `data' `case' "" "" hr_df `hdf'
    rpost test `data' `case' "" "" hr_p `hp'
    rpost test `data' `case' "" "" hr_F `hF'
    rpost test `data' `case' "" "" hr_N e(N)
    rpost test `data' `case' "" "" hr_N_clust e(N_clust)
    display "  robust Hausman (`case'): chi2 " %16.10f `chi' " on `hdf' df"
    drop q_* w_*
end

foreach D in b u {
    if "`D'" == "b" use "`datadir'/sim_panel.dta", clear
    else use "`datadir'/sim_panel_unbal.dta", clear
    xtset household year
    sort household year
    generate byte emp2 = employment == 2
    generate byte emp3 = employment == 3
    generate byte reg2 = region == 2
    generate byte reg3 = region == 3
    generate byte reg4 = region == 4
    forvalues y = 2020/2024 {
        generate byte yr`y' = year == `y'
    }

    * the panel summary
    tempvar Ti gap anygap
    quietly bysort household: generate `Ti' = _N
    quietly by household: generate byte `gap' = _n > 1 & year - year[_n-1] > 1
    quietly by household: egen byte `anygap' = max(`gap')
    quietly tabulate household
    rpost panel `D' panel "" "" units r(r)
    rpost panel `D' panel "" "" N _N
    quietly summarize `Ti'
    local tmin = r(min)
    local tmax = r(max)
    rpost panel `D' panel "" "" T_min `tmin'
    rpost panel `D' panel "" "" T_max `tmax'
    quietly summarize `Ti' if household != household[_n-1]
    local tmean = r(mean)
    rpost panel `D' panel "" "" T_mean `tmean'
    quietly count if household != household[_n-1] & `anygap'
    rpost panel `D' panel "" "" gaps r(N)
    quietly count if household != household[_n-1] & `Ti' == 1
    rpost panel `D' panel "" "" singletons r(N)
    drop `Ti' `gap' `anygap'

    local XA "income_k debt_ratio educ_yrs i.employment i.region"
    local XT "income_k debt_ratio i.employment"
    local CL "vce(cluster household)"
    local XN "income_k debt_ratio educ_yrs emp2 emp3 reg2 reg3 reg4"
    local TV "income_k debt_ratio emp2 emp3"
    local YN "yr2020 yr2021 yr2022 yr2023 yr2024"

    * pooled OLS
    regress savings_pct `XA'
    postfit `D' pool_model
    regress savings_pct `XA', `CL'
    postfit `D' pool_cluster
    regress savings_pct `XA' [pweight = hh_weight], `CL'
    postfit `D' pool_pw
    regress savings_pct `XA' i.year, `CL'
    postfit `D' pool2_cluster
    regress savings_pct `XA' i.year [pweight = hh_weight], `CL'
    postfit `D' pool2_pw

    * fixed effects
    xtreg savings_pct `XT', fe
    postfit `D' fe_model
    estimates store fe
    xtreg savings_pct `XT', fe `CL'
    postfit `D' fe_cluster
    xtreg savings_pct `XT' [pweight = hh_weight], fe `CL'
    postfit `D' fe_pw
    xtreg savings_pct `XT' i.year, fe
    postfit `D' fe2_model
    estimates store fe2
    xtreg savings_pct `XT' i.year, fe `CL'
    postfit `D' fe2_cluster
    xtreg savings_pct `XT' i.year [pweight = hh_weight], fe `CL'
    postfit `D' fe2_pw

    * random effects (sa), the tests
    xtreg savings_pct `XA', re sa
    postfit `D' re_model
    estimates store re
    xttest0
    local lm = r(lm)
    local lmp = r(p)
    rpost test `D' re_model "" "" lm `lm'
    rpost test `D' re_model "" "" lm_p `lmp'
    hausman fe re, sigmamore
    local hc = r(chi2)
    local hd = r(df)
    local hp = r(p)
    local hr = r(rank)
    rpost test `D' re_model "" "" haus_chi2 `hc'
    rpost test `D' re_model "" "" haus_df `hd'
    rpost test `D' re_model "" "" haus_p `hp'
    rpost test `D' re_model "" "" haus_rank `hr'
    hausman fe re
    local hc = r(chi2)
    local hd = r(df)
    rpost behavior `D' re_model "" "" haus_plain_chi2 `hc'
    rpost behavior `D' re_model "" "" haus_plain_df `hd'
    hausman fe re, sigmaless
    rpost behavior `D' re_model "" "" haus_less_chi2 r(chi2)
    xtreg savings_pct `XA', re sa `CL'
    postfit `D' re_cluster
    xtreg savings_pct `XN', re sa
    hrobust `D' re_cluster "`XN'" "`TV'"
    xtreg savings_pct `XA' i.year, re sa
    postfit `D' re2_model
    estimates store re2
    hausman fe2 re2, sigmamore
    local hc = r(chi2)
    local hd = r(df)
    local hp = r(p)
    local hr = r(rank)
    rpost test `D' re2_model "" "" haus_chi2 `hc'
    rpost test `D' re2_model "" "" haus_df `hd'
    rpost test `D' re2_model "" "" haus_p `hp'
    rpost test `D' re2_model "" "" haus_rank `hr'
    xtreg savings_pct `XA' i.year, re sa `CL'
    postfit `D' re2_cluster
    xtreg savings_pct `XN' `YN', re sa
    hrobust `D' re2_cluster "`XN' `YN'" "`TV' `YN'"
    xtreg savings_pct `XA', re
    rpost behavior `D' re_model "" "" default_sigma_u e(sigma_u)
    rpost behavior `D' re_model "" "" default_sigma_e e(sigma_e)

    * correlated random effects (sa)
    xtreg savings_pct `XA', cre sa
    postfit `D' cre_model
    xtreg savings_pct `XA', cre sa `CL'
    postfit `D' cre_cluster
    xtreg savings_pct `XA' i.year, cre sa
    postfit `D' cre2_model
    xtreg savings_pct `XA' i.year, cre sa `CL'
    postfit `D' cre2_cluster

    * between
    xtreg savings_pct `XA', be
    postfit `D' be_model

    * first differences
    regress D.savings_pct D.income_k D.debt_ratio D.emp2 D.emp3
    postfit `D' fd_model
    regress D.savings_pct D.income_k D.debt_ratio D.emp2 D.emp3, `CL'
    postfit `D' fd_cluster
    regress D.savings_pct D.income_k D.debt_ratio D.emp2 D.emp3 [pweight = hh_weight], `CL'
    postfit `D' fd_pw
    regress D.savings_pct D.income_k D.debt_ratio D.emp2 D.emp3 i.year, `CL'
    postfit `D' fd2_cluster
    regress D.savings_pct D.income_k D.debt_ratio D.emp2 D.emp3 i.year [pweight = hh_weight], `CL'
    postfit `D' fd2_pw
    estimates drop _all
}

frame F_ref {
    compress
    display "reference rows: " _N
    save "`refdir'/stata_panel.dta"
}
display "Done"
log close pr
