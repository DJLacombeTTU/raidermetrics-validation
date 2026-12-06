* z0_stata_zi.do
*
* Exploratory, for zero inflation in the count analyses (COUNT_SPEC.md,
* Phase Z0): how Stata's -zip- and -zinb- parameterize the zero-inflated
* Poisson and NB2 models with a logit or probit inflation equation; their
* OIM, robust and cluster variances and probability weights; exposure and
* offset in the count equation and the inflation equation's own offset;
* inflate(_cons); margins of E(y) = (1 - pi) mu, Pr(y = 0), the inflation
* probability pi and the count-part mean mu; what Stata 19 offers to test for
* zero inflation (vuong, forcevuong, zinb's zip option, estat ic, lrtest); and
* what the commands do with separation in the inflation equation, pi at its
* boundary, few zeros, the same variables in both equations, no zeros, all
* zeros, a factor in the inflation equation, and ZINB with alpha near 0.
* Nothing it writes is a reference file. It writes only to the folder named
* by the environment variable Z0_OUT, which must be set and lie outside the
* repository. Run in batch mode from the repository root (CLAUDE.md,
* Environment):
*   $env:Z0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\z0_work"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\z0_stata_zi.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, z0_stata_zi.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Add-ons: none (zip, zinb, poisson, nbreg, margins, estat and lrtest are
* Stata's own).
*
* Reads   validation/data/sim_count.dta
* Writes  <Z0_OUT>/z0_stata_zi_run.log      this script's own log
*         <Z0_OUT>/z0_data.dta              the data with the drawn outcomes
*                                           and the edge variables
*         <Z0_OUT>/z0_stata_results.dta     long form: part, case, quantity,
*                                           term, value, strvalue
*
* The main fits use late_payments_zi on x1, x2 and f1 with
* exposure(months_observed), and the inflation equation x2 and f1, which is
* the design of COUNT_SPEC Section 4 ("Simulated data"): pi =
* invlogit(-1.2 + 0.6 x2 - 0.5 High). Drawn here, with Stata's generator from
* seed 47261027 (a new block, above every seed in use), on sim_count's mean
* mu = months exp(-2.934827518208 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High)
* (the intercept asserted by script 49):
*   y_pois  Poisson(mu), no inflation
*   y_zip   0 with probability pi (the design's), Poisson(mu) otherwise
*   y_few   late_payments_zi + 1 at 90% of its zeros (about 5% zeros)
* The edge variables are deterministic functions of the data and row order.
*
* Parts
*   a  estimates and variances: zip and zinb, logit and probit inflation,
*      OIM, robust, cluster, probability weights; exposure against offset;
*      the inflation offset; inflate(_cons); default against tight tolerances
*   b  margins: E(y), Pr(y = 0), pi and mu, with AMEs, for a variable in the
*      count equation, the inflation equation, or both; predictive margins
*   c  tests: vuong, forcevuong, zinb's zip option, estat ic, lrtest, the
*      observed and predicted zeros
*   d  existence and identification
*   e  edge cases

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local out : env Z0_OUT
if "`out'" == "" {
    display as error "Z0_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture mkdir "`out'"
capture log close _all
log using "`out'/z0_stata_zi_run.log", replace text name(z0)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
which zip
which zinb

* ------------------------------------------------------------------ results
capture frame drop res
frame create res str8 part str40 case str24 quantity str80 term double value str244 strvalue

capture program drop rp
program define rp
    args part case quantity term value strvalue
    frame post res ("`part'") ("`case'") ("`quantity'") ("`term'") (`value') (`"`strvalue'"')
end

* Post every element of a matrix (row|column names for more than one row)
capture program drop rmat
program define rmat
    args part case quantity M
    local cn : colfullnames `M'
    local rn : rowfullnames `M'
    local r = rowsof(`M')
    local c = colsof(`M')
    forvalues i = 1/`r' {
        local ri : word `i' of `rn'
        forvalues j = 1/`c' {
            local cj : word `j' of `cn'
            local nm "`cj'"
            if `r' > 1 local nm "`ri'|`cj'"
            frame post res ("`part'") ("`case'") ("`quantity'") ("`nm'") (`M'[`i', `j']) ("")
        }
    }
end

* The current fit: e(b), e(V), every e() scalar and the main macros
capture program drop rfit
program define rfit
    args part case
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    rmat `part' `case' b `b'
    rmat `part' `case' V `V'
    local sc : e(scalars)
    foreach s of local sc {
        rp `part' `case' `s' "" e(`s')
    }
    foreach s in cmd vce vcetype chi2type wtype crittype inflate offset offset1 offset2 {
        rp `part' `case' `s' "" . "`e(`s')'"
    }
end

* The messages of a captured run: Notes, warnings, iteration markers
capture program drop emsgs
program define emsgs
    args part case file rc
    local k = 0
    local nc = 0
    local bu = 0
    local last ""
    tempname fh
    file open `fh' using "`file'", read text
    file read `fh' line
    local eof = r(eof)
    while `eof' == 0 {
        local t `"`macval(line)'"'
        file read `fh' line
        local eof = r(eof)
        while `eof' == 0 & substr(`"`macval(line)'"', 1, 2) == "> " {
            local more = substr(`"`macval(line)'"', 3, .)
            local t `"`macval(t)'`macval(more)'"'
            file read `fh' line
            local eof = r(eof)
        }
        local t = strtrim(subinstr(`"`macval(t)'"', `"""', "'", .))
        if `"`macval(t)'"' != "" local last `"`macval(t)'"'
        if strpos(`"`macval(t)'"', "(not concave)") local ++nc
        else if strpos(`"`macval(t)'"', "(backed up)") local ++bu
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|does not vary|responsible|negative|r\([0-9]+\);|LR test|chibar2|Vuong|[Vv]uong|appropriate|zero|flat|discontinuous|missing)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            rp `part' `case' msg line`k' . `"`macval(t)'"'
            display as text `"  message: `macval(t)'"'
        }
    }
    file close `fh'
    rp `part' `case' n_not_concave "" `nc'
    rp `part' `case' n_backed_up "" `bu'
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        rp `part' `case' last_line "" . `"`macval(last)'"'
    }
end

* Run a command under capture noisily with its output in a temporary log
* (read by emsgs), then record the return code, the time, and, when e(b)
* was posted, the fit and its diagnostics: the largest |b|, the number of
* missing or nonpositive variances, the rank of e(V). A fit that posted e(b)
* is stored under the case name.
capture program drop efit
program define efit
    gettoken part 0 : 0
    gettoken case 0 : 0
    display as text _n "==== `part' `case': `0'"
    tempfile mf
    gettoken w1 : 0
    local post = inlist("`w1'", "estat", "lrtest")
    if !`post' ereturn clear
    timer clear 1
    timer on 1
    quietly log off z0
    quietly log using "`mf'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    tempname S
    local hasS = 0
    if `post' {
        foreach s in chi2 p df chi2_d p_d {
            capture frame post res ("`part'") ("`case'") ("r_`s'") ("") (r(`s')) ("")
        }
        capture matrix `S' = r(S)
        local hasS = !_rc
    }
    quietly log close msgs
    quietly log on z0
    timer off 1
    quietly timer list 1
    rp `part' `case' seconds "" r(t1)
    rp `part' `case' rc "" `rc'
    display as text "  return code `rc'"
    emsgs `part' `case' "`mf'.log" `rc'
    erase "`mf'.log"
    if `hasS' rmat `part' `case' S `S'
    if `post' exit
    capture confirm matrix e(b)
    if _rc exit
    if "`e(cmd)'" == "" exit
    rfit `part' `case'
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    mata: z0_info("`b'", "`V'")
    rp `part' `case' maxabsb "" z0_maxb
    rp `part' `case' n_bad_var "" z0_nbad
    rp `part' `case' n_zero_var "" z0_nzero
    rp `part' `case' rank_V "" z0_rank
    display as text "  N " e(N) ", ll " %20.0g e(ll) ", converged " e(converged) ", iterations " e(ic) ", max|b| " %12.0g z0_maxb ", missing variances " z0_nbad ", zero " z0_nzero ", rank(V) " z0_rank
    capture estimates store `case'
end

* margins after the stored estimates `est': r(b) and r(V), as case
* <est>_m_<name>
capture program drop rmarg
program define rmarg
    args part est name spec
    tempname T
    estimates restore `est'
    display as text _n "==== margins `est' `name': `spec'"
    capture noisily margins `spec'
    if _rc {
        rp `part' `est'_m_`name' rc "" _rc
        exit
    }
    matrix `T' = r(b)
    rmat `part' `est'_m_`name' b `T'
    matrix `T' = r(V)
    rmat `part' `est'_m_`name' V `T'
end

* The observed and the average predicted zeros (and the average pi) after the
* stored estimates `est', on its estimation sample
capture program drop rzeros
program define rzeros
    args part est
    estimates restore `est'
    tempvar p0 pz
    quietly predict double `p0' if e(sample), pr(0)
    quietly summarize `p0' if e(sample)
    rp `part' `est' pred_zeros_mean "" r(mean)
    quietly count if e(sample) & `e(depvar)' == 0
    rp `part' `est' obs_zeros "" r(N)
    if inlist("`e(cmd)'", "zip", "zinb") {
        quietly predict double `pz' if e(sample), pr
        quietly summarize `pz' if e(sample)
        rp `part' `est' pi_mean "" r(mean)
    }
end

mata:
void z0_info(string scalar bn, string scalar vn)
{
    real matrix b, V
    real colvector d
    b = st_matrix(bn)
    V = st_matrix(vn)
    d = diagonal(V)
    st_numscalar("z0_maxb", max(abs(b)))
    st_numscalar("z0_nbad", sum(d :>= .))
    st_numscalar("z0_nzero", sum(d :== 0))
    st_numscalar("z0_rank", hasmissing(V) ? -1 : rank(V))
}
end

* ------------------------------------------------------------------ data
use validation/data/sim_count.dta, clear
assert _N == 2000
gen long row = _n
gen double lnmonths = ln(months_observed)
gen byte middle = f1 == 2
gen byte high = f1 == 3
* the inflation equation's own offset (arbitrary, known)
gen double oz = 0.3 * x1
set seed 47261027
gen double mu = months_observed * exp(-2.934827518208 + 0.5 * x1 - 0.4 * x2 + 0.3 * middle + 0.6 * high)
gen double pi_true = invlogit(-1.2 + 0.6 * x2 - 0.5 * high)
gen long y_pois = rpoisson(mu)
gen double u_zip = runiform()
gen long y_zip = cond(u_zip < pi_true, 0, rpoisson(mu))
gen double u_few = runiform()
gen long y_few = late_payments_zi + (late_payments_zi == 0 & u_few < 0.9)
* edge variables, deterministic
gen long y_nozero = late_payments_zi + 1
gen long y_allzero = 0
gen byte dpos = mod(row, 10) == 0 & late_payments_zi > 0
gen byte dzero = mod(row, 10) == 0 & late_payments_zi == 0
gen double x_zint = cond(late_payments_zi == 0, exp(x2), 0)
gen double x_zpos = cond(late_payments_zi == 0, 0, exp(x1))
gen byte f4 = f1
replace f4 = 4 if dzero
gen byte f4p = f1
replace f4p = 4 if dpos
foreach v in y_pois y_zip y_few late_payments late_payments_zi {
    quietly count if `v' == 0
    rp data rows zeros_`v' "" r(N)
    quietly summarize `v'
    rp data rows mean_`v' "" r(mean)
    rp data rows var_`v' "" r(Var)
}
foreach v in dpos dzero {
    quietly count if `v'
    rp data rows n_`v' "" r(N)
}
quietly summarize pi_true
rp data rows mean_pi_true "" r(mean)
save "`out'/z0_data.dta", replace

local CNT "x1 x2 i.f1"
local INF "x2 i.f1"
local EXP "exposure(months_observed)"

* ================================================================ part a
* ZIP and ZINB, logit inflation, the four variances
foreach m in zip zinb {
    efit a `m'_oim `m' late_payments_zi `CNT', inflate(`INF') `EXP' `TOL'
    efit a `m'_rob `m' late_payments_zi `CNT', inflate(`INF') `EXP' vce(robust) `TOL'
    efit a `m'_cl `m' late_payments_zi `CNT', inflate(`INF') `EXP' vce(cluster cluster_id) `TOL'
    efit a `m'_pw `m' late_payments_zi `CNT' [pw = w], inflate(`INF') `EXP' vce(robust) `TOL'
    efit a `m'_pwcl `m' late_payments_zi `CNT' [pw = w], inflate(`INF') `EXP' vce(cluster cluster_id) `TOL'
    * probit inflation
    efit a `m'_prb_oim `m' late_payments_zi `CNT', inflate(`INF') probit `EXP' `TOL'
    efit a `m'_prb_rob `m' late_payments_zi `CNT', inflate(`INF') probit `EXP' vce(robust) `TOL'
    * offset ln(months) in place of the exposure
    efit a `m'_off `m' late_payments_zi `CNT', inflate(`INF') offset(lnmonths) `TOL'
    * the inflation equation's own offset
    efit a `m'_ioff `m' late_payments_zi `CNT', inflate(`INF', offset(oz)) `EXP' `TOL'
    * intercept-only inflation
    efit a `m'_icons `m' late_payments_zi `CNT', inflate(_cons) `EXP' `TOL'
    efit a `m'_icons_prb `m' late_payments_zi `CNT', inflate(_cons) probit `EXP' `TOL'
    * default tolerances
    efit a `m'_default `m' late_payments_zi `CNT', inflate(`INF') `EXP'
    * the same variables in both equations
    efit a `m'_same `m' late_payments_zi `CNT', inflate(`CNT') `EXP' `TOL'
    * a variable only in the inflation equation (x2), only in the count
    * equation (x1), in both (f1)
    efit a `m'_b `m' late_payments_zi x1 i.f1, inflate(`INF') `EXP' `TOL'
}
* the plain models on the same sample, for the tests
efit a pois_oim poisson late_payments_zi `CNT', `EXP' `TOL'
efit a nb2_oim nbreg late_payments_zi `CNT', `EXP' `TOL'
* the inflation offset in predict: pr includes it
estimates restore zip_ioff
predict double pz_ioff, pr
predict double xbz_ioff, xb equation(inflate)
gen double chk_ioff = abs(pz_ioff - invlogit(xbz_ioff))
quietly summarize chk_ioff
rp a zip_ioff pr_vs_invlogit_xb_inflate "" r(max)
predict double xbz_ioff_nooff, xb equation(inflate) nooffset
gen double chk_ioff2 = abs(xbz_ioff - xbz_ioff_nooff - oz)
quietly summarize chk_ioff2
rp a zip_ioff xb_inflate_includes_oz "" r(max)

* ================================================================ part b
foreach e in zip_oim zinb_oim zip_rob zip_prb_oim zip_b zinb_b {
    rmarg b `e' n ", predict(n)"
    rmarg b `e' n_ame ", dydx(*) predict(n)"
    rmarg b `e' p0 ", predict(pr(0))"
    rmarg b `e' p0_ame ", dydx(*) predict(pr(0))"
    rmarg b `e' pi ", predict(pr)"
    rmarg b `e' pi_ame ", dydx(*) predict(pr)"
    rmarg b `e' mu ", expression(exp(predict(xb)))"
    rmarg b `e' mu_ame ", dydx(*) expression(exp(predict(xb)))"
    rmarg b `e' n_pm "f1, predict(n)"
}
foreach e in zip_oim zinb_oim {
    rmarg b `e' ir ", predict(ir)"
    rmarg b `e' p1 ", predict(pr(1))"
}

* ================================================================ part c
* vuong: refused; forcevuong: computed (OIM only, no weights)
efit c zip_vuong zip late_payments_zi `CNT', inflate(`INF') `EXP' vuong `TOL'
efit c zip_forcev zip late_payments_zi `CNT', inflate(`INF') `EXP' forcevuong `TOL'
efit c zip_forcev_icons zip late_payments_zi `CNT', inflate(_cons) `EXP' forcevuong `TOL'
efit c zip_forcev_rob zip late_payments_zi `CNT', inflate(`INF') `EXP' forcevuong vce(robust) `TOL'
efit c zinb_vuong zinb late_payments_zi `CNT', inflate(`INF') `EXP' vuong `TOL'
efit c zinb_forcev zinb late_payments_zi `CNT', inflate(`INF') `EXP' forcevuong `TOL'
* zinb's zip option: the LR test of ZINB against ZIP
efit c zinb_zipopt zinb late_payments_zi `CNT', inflate(`INF') `EXP' zip `TOL'
efit c zinb_zipopt_icons zinb late_payments_zi `CNT', inflate(_cons) `EXP' zip `TOL'
efit c zinb_zipopt_rob zinb late_payments_zi `CNT', inflate(`INF') `EXP' zip vce(robust) `TOL'
* the forcevuong statistic on data without inflation
efit c pz_forcev zip y_pois `CNT', inflate(`INF') `EXP' forcevuong `TOL'
efit c pz_forcev_icons zip y_pois `CNT', inflate(_cons) `EXP' forcevuong `TOL'
efit c nbz_forcev zip late_payments `CNT', inflate(`INF') `EXP' forcevuong `TOL'
efit c pois_y_pois poisson y_pois `CNT', `EXP' `TOL'
efit c pois_lp poisson late_payments `CNT', `EXP' `TOL'
* estat ic and lrtest
foreach e in zip_oim zinb_oim pois_oim nb2_oim zip_icons zinb_icons zip_rob zip_pw {
    estimates restore `e'
    efit c `e'_ic estat ic
}
estimates restore zip_oim
efit c lr_zip_pois lrtest zip_oim pois_oim
efit c lr_zip_pois_force lrtest zip_oim pois_oim, force
efit c lr_zinb_nb_force lrtest zinb_oim nb2_oim, force
efit c lr_zinb_zip lrtest zinb_oim zip_oim
efit c lr_zinb_zip_force lrtest zinb_oim zip_oim, force
foreach e in zip_oim zinb_oim pois_oim nb2_oim zip_icons zinb_icons zip_prb_oim {
    rzeros c `e'
}

* ================================================================ part d
* separation in the inflation equation: an indicator whose rows are all
* positive (pi -> 0), all zero (pi -> 1); a covariate positive only at the
* zeros; a covariate positive only at the positive counts
efit d dpos_inf zip late_payments_zi `CNT', inflate(`INF' dpos) `EXP' `TOL'
efit d dpos_inf_nb zinb late_payments_zi `CNT', inflate(`INF' dpos) `EXP' `TOL'
efit d dzero_inf zip late_payments_zi `CNT', inflate(`INF' dzero) `EXP' `TOL'
efit d dzero_inf_nb zinb late_payments_zi `CNT', inflate(`INF' dzero) `EXP' `TOL'
efit d dzero_cnt zip late_payments_zi `CNT' dzero, inflate(`INF') `EXP' `TOL'
efit d dzero_both zip late_payments_zi `CNT' dzero, inflate(`INF' dzero) `EXP' `TOL'
efit d dpos_cnt zip late_payments_zi `CNT' dpos, inflate(`INF') `EXP' `TOL'
efit d xzint_inf zip late_payments_zi `CNT', inflate(`INF' x_zint) `EXP' `TOL'
efit d xzpos_inf zip late_payments_zi `CNT', inflate(`INF' x_zpos) `EXP' `TOL'
efit d xzpos_cnt zip late_payments_zi `CNT' x_zpos, inflate(`INF') `EXP' `TOL'
* the same at the default tolerances, as a student would run them
efit d dpos_inf_def zip late_payments_zi `CNT', inflate(`INF' dpos) `EXP'
efit d dzero_inf_def zip late_payments_zi `CNT', inflate(`INF' dzero) `EXP'
efit d xzpos_inf_def zip late_payments_zi `CNT', inflate(`INF' x_zpos) `EXP'
* a factor level all at zero, and one all positive, in the inflation equation
efit d f4_inf zip late_payments_zi `CNT', inflate(x2 i.f4) `EXP' `TOL'
efit d f4p_inf zip late_payments_zi `CNT', inflate(x2 i.f4p) `EXP' `TOL'
* pi at its boundary: no inflation in the data
efit d ypois_icons zip y_pois `CNT', inflate(_cons) `EXP' `TOL'
efit d ypois_inf zip y_pois `CNT', inflate(`INF') `EXP' `TOL'
efit d ypois_icons_def zip y_pois `CNT', inflate(_cons) `EXP'
efit d lp_zinb_icons zinb late_payments `CNT', inflate(_cons) `EXP' `TOL'
efit d lp_zinb_inf zinb late_payments `CNT', inflate(`INF') `EXP' `TOL'
efit d lp_zinb_icons_def zinb late_payments `CNT', inflate(_cons) `EXP'
efit d lp_zip_inf zip late_payments `CNT', inflate(`INF') `EXP' `TOL'
efit d lp_nb2 nbreg late_payments `CNT', `EXP' `TOL'
* few zeros
efit d yfew_zip zip y_few `CNT', inflate(`INF') `EXP' `TOL'
efit d yfew_zinb zinb y_few `CNT', inflate(`INF') `EXP' `TOL'
* the correctly specified ZIP, and ZINB on it (alpha near 0)
efit d yzip_zip zip y_zip `CNT', inflate(`INF') `EXP' `TOL'
efit d yzip_zinb zinb y_zip `CNT', inflate(`INF') `EXP' `TOL'
efit d yzip_zinb_def zinb y_zip `CNT', inflate(`INF') `EXP'
efit d yzip_zinb_zipopt zinb y_zip `CNT', inflate(`INF') `EXP' zip `TOL'

* ================================================================ part e
efit e nozero_zip zip y_nozero `CNT', inflate(`INF') `EXP' `TOL'
efit e nozero_zip_icons zip y_nozero `CNT', inflate(_cons) `EXP' `TOL'
efit e nozero_zinb zinb y_nozero `CNT', inflate(`INF') `EXP' `TOL'
efit e allzero_zip zip y_allzero `CNT', inflate(`INF') `EXP' `TOL'
efit e allzero_zinb zinb y_allzero `CNT', inflate(`INF') `EXP' `TOL'
efit e noinflate zip late_payments_zi `CNT', `EXP' `TOL'
efit e exp_and_off zip late_payments_zi `CNT', inflate(`INF') `EXP' offset(lnmonths) `TOL'
efit e zip_pw_oim zip late_payments_zi `CNT' [pw = w], inflate(`INF') `EXP' vce(oim) `TOL'
efit e zip_fw zip late_payments_zi `CNT' [fw = months_observed], inflate(`INF') `EXP' `TOL'
efit e zinb_cl_icons zinb late_payments_zi `CNT', inflate(_cons) `EXP' vce(cluster cluster_id) `TOL'
efit e zip_noconst_inf zip late_payments_zi `CNT', inflate(`INF', noconstant) `EXP' `TOL'

* ------------------------------------------------------------------ save
frame res {
    compress
    save "`out'/z0_stata_results.dta", replace
    display "results: " _N " rows"
}
display "done " c(current_date) " " c(current_time)
log close z0
