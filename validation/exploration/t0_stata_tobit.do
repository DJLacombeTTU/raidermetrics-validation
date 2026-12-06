* t0_stata_tobit.do
*
* Exploratory, for the Tobit and truncated regression analyses (TOBIT_SPEC.md,
* Phase T0): how Stata's -tobit- (left, right and two-limit censoring, limits
* in variables), -truncreg- and -intreg- parameterize the models; their OIM,
* robust and cluster variances and probability weights; predict and margins
* (xb, ystar(a,b), e(a,b), pr(a,b); AMEs and MEMs); what they do when the MLE
* does not exist (no uncensored rows, a perfect fit, a level or covariate
* that predicts censoring; truncated samples more dispersed than the model
* allows); the edge cases (no row at a limit, every row at a limit, limits
* outside the data, rows at or beyond a truncation point, heavy truncation,
* collinearity); and the fit statistics and tests (LR and Wald, e(r2_p),
* estat ic, lrtest, the pieces of Cragg's test). Nothing it writes is a
* reference file. It writes only to the folder named by the environment
* variable T0_OUT, which must be set and lie outside the repository.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   $env:T0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\t0_work"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\t0_stata_tobit.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, t0_stata_tobit.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Add-ons: none (tobit, truncreg, intreg, probit, regress, margins and estat
* are Stata's own).
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  <T0_OUT>/t0_stata_tobit_run.log    this script's own log
*         <T0_OUT>/t0_data.dta               the data with the drawn outcomes,
*                                            the edge variables and Stata's
*                                            row-level predictions
*         <T0_OUT>/t0_stata_results.dta      long form: part, case, quantity,
*                                            term, value, strvalue
*
* The data, on the x1, x2, f1, cluster_id and w of sim_ols_pw (2,000 rows, 40
* clusters): xb = 0.3 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High.
*   ystar  xb + e, e = 0.5 a_g + sqrt(0.75) u, a_g ~ N(0, 1) per cluster and
*          u ~ N(0, 1): e ~ N(0, 1) in every row, correlated within clusters
*   yl     max(ystar, 0)            left-censored at 0
*   yr     min(ystar, 2)            right-censored at 2
*   y2     min(max(ystar, 0), 2)    censored at 0 and 2
*   yv     ystar censored at lv and uv, limits that vary by row: lv = -0.5 in
*          every third row and 0 otherwise, uv = 1.5 + a uniform on (0, 1)
*   lo, hi yv as an interval (lo missing when left-censored, hi missing when
*          right-censored), for intreg
*   yt     xb + u_t drawn from N(xb, 1) truncated below at 0 (inverse CDF of
*          one uniform per row): the truncated regression model holds exactly
*   yt2    the same uniform, truncated to (0, 2)
*   ytv    the same uniform, truncated below at lv
* Seed (Stata's generator): 48261027, above every seed in use (the largest,
* R 47561027 + 1000 in script 55; COUNT_SPEC.md, Section 4, "Seed blocks");
* the edge variables are deterministic or use the same stream, in order.
*
* Parts
*   a  Tobit: estimates, e(b)'s names, the variances, weights, margins and
*      predictions; limits in variables, with and without version control;
*      intreg on the same intervals
*   b  truncreg: estimates, variances, weights, margins, predictions; two
*      truncation points; a truncation point in a variable
*   c  existence of the MLE
*   d  edge cases
*   e  fit statistics and tests

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local out : env T0_OUT
if "`out'" == "" {
    display as error "T0_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture mkdir "`out'"
capture log close _all
log using "`out'/t0_stata_tobit_run.log", replace text name(t0)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
which tobit
which truncreg
which intreg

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

* The current fit: e(b), e(V), the e() scalars and macros
capture program drop rfit
program define rfit
    args part case
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    rmat `part' `case' b `b'
    rmat `part' `case' V `V'
    foreach s in N N_clust N_unc N_lc N_rc N_trunc ll ll_0 chi2 df_m p r2_p rank ic converged sigma k {
        capture rp `part' `case' `s' "" e(`s')
    }
    foreach s in cmd vce vcetype chi2type wtype crittype llopt ulopt depvar {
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|does not vary|negative|r\([0-9]+\);|LR test|truncated|censored|not found|unrecognized|no observations|insufficient|initial values)") {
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
* missing or nonpositive variances, the rank of e(V).
capture program drop efit
program define efit
    gettoken part 0 : 0
    gettoken case 0 : 0
    display as text _n "==== `part' `case': `0'"
    tempfile mf
    gettoken w1 : 0
    local post = inlist("`w1'", "estat", "lrtest", "test")
    if !`post' ereturn clear
    timer clear 1
    timer on 1
    quietly log off t0
    quietly log using "`mf'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    * r() is copied before anything else runs: frame post clears it. After
    * an estimation command, r(table) (its df row is missing for z
    * statistics); after a postestimation command, its statistics.
    tempname S RT
    local hasS = 0
    capture matrix `RT' = r(table)
    local hasRT = !_rc & !`post'
    if `post' {
        foreach s in chi2 p df F df_r {
            local r`s' = r(`s')
        }
        capture matrix `S' = r(S)
        local hasS = !_rc
        foreach s in chi2 p df F df_r {
            capture frame post res ("`part'") ("`case'") ("r_`s'") ("") (`r`s'') ("")
        }
    }
    quietly log close msgs
    quietly log on t0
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
    if `hasRT' rmat `part' `case' table `RT'
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    mata: t0_info("`b'", "`V'")
    rp `part' `case' maxabsb "" t0_maxb
    rp `part' `case' n_bad_var "" t0_nbad
    rp `part' `case' n_zero_var "" t0_nzero
    rp `part' `case' rank_V "" t0_rank
    display as text "  N " e(N) ", ll " %20.0g e(ll) ", converged " e(converged) ", iterations " e(ic) ", max|b| " %12.0g t0_maxb ", missing variances " t0_nbad ", zero " t0_nzero ", rank(V) " t0_rank
end

* margins after the stored estimates `est': r(b), r(V) and r(at), as case
* <est>_m_<name>; a failure is recorded, not fatal
capture program drop rmarg
program define rmarg
    args part est name spec
    tempname B V A
    estimates restore `est'
    capture noisily margins `spec'
    local rc = _rc
    * r() is copied before anything else runs: frame post (in rp) clears it
    if !`rc' {
        matrix `B' = r(b)
        matrix `V' = r(V)
        capture matrix `A' = r(at)
        local hasat = !_rc
    }
    rp `part' `est'_m_`name' rc "" `rc'
    if `rc' exit
    rmat `part' `est'_m_`name' b `B'
    rmat `part' `est'_m_`name' V `V'
    if `hasat' rmat `part' `est'_m_`name' at `A'
end

* The four statistics, as AMEs, MEMs and average predictions, after `est'
* with limits a and b (numbers, variables or .)
capture program drop rmarg4
program define rmarg4
    args part est a b
    foreach st in xb ystar e pr {
        local p "predict(`st'(`a',`b'))"
        if "`st'" == "xb" local p "predict(xb)"
        rmarg `part' `est' ame_`st' ", dydx(*) `p'"
        rmarg `part' `est' mem_`st' ", dydx(*) `p' atmeans"
        rmarg `part' `est' avg_`st' ", `p'"
    }
end

mata:
void t0_info(string scalar bn, string scalar vn)
{
    real matrix b, V
    real colvector d
    b = st_matrix(bn)
    V = st_matrix(vn)
    d = diagonal(V)
    st_numscalar("t0_maxb", max(abs(b)))
    st_numscalar("t0_nbad", sum(d :>= .))
    st_numscalar("t0_nzero", sum(d :== 0))
    st_numscalar("t0_rank", hasmissing(V) ? -1 : rank(V))
}
end

* ------------------------------------------------------------------ data
use validation/data/sim_ols_pw.dta, clear
assert _N == 2000
gen long row = _n
set seed 48261027
* one a_g per cluster, drawn in cluster order
preserve
keep cluster_id
duplicates drop
sort cluster_id
gen double a_g = rnormal()
tempfile ag
save `ag'
restore
merge m:1 cluster_id using `ag', assert(match) nogenerate
sort row
gen byte d2 = f1 == 2
gen byte d3 = f1 == 3
gen double xb = 0.3 + 0.5 * x1 - 0.4 * x2 + 0.3 * d2 + 0.6 * d3
gen double u = rnormal()
gen double ystar = xb + 0.5 * a_g + sqrt(0.75) * u
gen double yl = max(ystar, 0)
gen double yr = min(ystar, 2)
gen double y2 = min(max(ystar, 0), 2)
gen double lv = cond(mod(row, 3) == 0, -0.5, 0)
gen double uv = 1.5 + runiform()
gen double yv = min(max(ystar, lv), uv)
gen double lo = cond(yv <= lv, ., yv)
gen double hi = cond(yv >= uv, ., yv)
gen double ut = runiform()
gen double yt = xb + invnormal(normal(-xb) + ut * (1 - normal(-xb)))
gen double yt2 = xb + invnormal(normal(-xb) + ut * (normal(2 - xb) - normal(-xb)))
gen double ytv = xb + invnormal(normal(lv - xb) + ut * (1 - normal(lv - xb)))
* existence and edge variables
gen double y_pf = max(xb, 0)
gen double y_allc = 0
gen double y_both = cond(ystar < 1, 0, 2)
gen byte icens = yl == 0
gen long crank = sum(icens)
gen byte f_lim = f1
replace f_lim = 4 if icens & crank <= 40
gen long urank = sum(!icens)
gen byte f_rare = f_lim
replace f_rare = 4 if !icens & urank == 1
gen double x_cint = cond(icens, exp(x2), 0)
gen double x_cpos = cond(icens, 0, exp(x1))
gen double y_tln = exp(rnormal())
gen double y_texp = -ln(runiform())
gen double y_tbeta = 2 * rbeta(0.5, 0.5)
gen double x3 = 2 * x1 - x2
gen double y_s = y2 / 100
gen byte ypos = yl > 0
summarize ystar yl yr y2 yv yt yt2 ytv y_tln y_texp y_tbeta
foreach v in yl y2 {
    quietly count if `v' <= 0
    rp data "" n_at_0 `v' r(N)
}
quietly count if yr >= 2
rp data "" n_at_2 yr r(N)
quietly count if y2 >= 2
rp data "" n_at_2 y2 r(N)
quietly count if yv <= lv
rp data "" n_at_lv yv r(N)
quietly count if yv >= uv
rp data "" n_at_uv yv r(N)
foreach v in ystar yt yt2 ytv y_tln y_texp y_tbeta {
    quietly summarize `v'
    rp data "" mean `v' r(mean)
    rp data "" sd `v' r(sd)
    rp data "" min `v' r(min)
    rp data "" max `v' r(max)
}

* ===================================================================== a  Tobit
efit a t_left tobit yl x1 x2 i.f1, ll(0) `TOL'
estimates store t_left
efit a t_left_default tobit yl x1 x2 i.f1, ll(0)
efit a t_right tobit yr x1 x2 i.f1, ul(2) `TOL'
estimates store t_right
efit a t_two tobit y2 x1 x2 i.f1, ll(0) ul(2) `TOL'
estimates store t_two
efit a t_two_rob tobit y2 x1 x2 i.f1, ll(0) ul(2) vce(robust) `TOL'
estimates store t_two_rob
efit a t_two_cl tobit y2 x1 x2 i.f1, ll(0) ul(2) vce(cluster cluster_id) `TOL'
estimates store t_two_cl
efit a t_two_pw tobit y2 x1 x2 i.f1 [pw = w], ll(0) ul(2) `TOL'
estimates store t_two_pw
efit a t_two_pw_cl tobit y2 x1 x2 i.f1 [pw = w], ll(0) ul(2) vce(cluster cluster_id) `TOL'
estimates store t_two_pw_cl
efit a t_two_auto tobit y2 x1 x2 i.f1, ll ul `TOL'
efit a t_two_v14 version 14: tobit y2 x1 x2 i.f1, ll(0) ul(2)
efit a t_var tobit yv x1 x2 i.f1, ll(lv) ul(uv) `TOL'
estimates store t_var
efit a t_var_v14 version 14: tobit yv x1 x2 i.f1, ll(lv) ul(uv)
efit a i_var intreg lo hi x1 x2 i.f1, `TOL'
estimates store i_var

rmarg4 a t_left 0 .
rmarg4 a t_right . 2
rmarg4 a t_two 0 2
rmarg4 a t_two_rob 0 2
rmarg4 a t_two_cl 0 2
rmarg4 a t_two_pw 0 2
rmarg4 a t_var lv uv

* row-level predictions after t_two and t_var
estimates restore t_two
predict double p2_xb, xb
predict double p2_ystar, ystar(0, 2)
predict double p2_e, e(0, 2)
predict double p2_pr, pr(0, 2)
predict double p2_pr0, pr(., 0)
estimates restore t_var
predict double pv_ystar, ystar(lv, uv)
predict double pv_e, e(lv, uv)
predict double pv_pr, pr(lv, uv)

* ===================================================================== b  truncreg
efit b tr_left truncreg yt x1 x2 i.f1, ll(0) `TOL'
estimates store tr_left
efit b tr_left_default truncreg yt x1 x2 i.f1, ll(0)
efit b tr_left_rob truncreg yt x1 x2 i.f1, ll(0) vce(robust) `TOL'
estimates store tr_left_rob
efit b tr_left_cl truncreg yt x1 x2 i.f1, ll(0) vce(cluster cluster_id) `TOL'
estimates store tr_left_cl
efit b tr_left_pw truncreg yt x1 x2 i.f1 [pw = w], ll(0) `TOL'
estimates store tr_left_pw
efit b tr_left_pw_cl truncreg yt x1 x2 i.f1 [pw = w], ll(0) vce(cluster cluster_id) `TOL'
efit b tr_two truncreg yt2 x1 x2 i.f1, ll(0) ul(2) `TOL'
estimates store tr_two
efit b tr_two_default truncreg yt2 x1 x2 i.f1, ll(0) ul(2)
estimates store tr_two_default
efit b tr_var truncreg ytv x1 x2 i.f1, ll(lv) `TOL'
estimates store tr_var

rmarg4 b tr_left 0 .
rmarg4 b tr_left_pw 0 .
rmarg4 b tr_two_default 0 2
rmarg b tr_var ame_e ", dydx(*) predict(e(lv, .))"

estimates restore tr_left
predict double pt_xb, xb
predict double pt_e, e(0, .)
predict double pt_pr, pr(0, .)
predict double pt_ystar, ystar(0, .)

* ===================================================================== c  existence
efit c ex_pf tobit y_pf x1 x2 i.f1, ll(0) `TOL'
efit c ex_pf_default tobit y_pf x1 x2 i.f1, ll(0)
efit c ex_allc tobit y_allc x1 x2 i.f1, ll(0) `TOL'
efit c ex_both tobit y_both x1 x2 i.f1, ll(0) ul(2) `TOL'
efit c ex_flim tobit yl x1 x2 i.f_lim, ll(0) `TOL'
efit c ex_flim_default tobit yl x1 x2 i.f_lim, ll(0)
efit c ex_frare tobit yl x1 x2 i.f_rare, ll(0) `TOL'
efit c ex_xcint tobit yl x1 x2 x_cint i.f1, ll(0) `TOL'
efit c ex_xcint_default tobit yl x1 x2 x_cint i.f1, ll(0)
efit c ex_xcpos tobit yl x1 x2 x_cpos i.f1, ll(0) `TOL'
efit c ex_tln0 truncreg y_tln, ll(0) `TOL'
efit c ex_tln truncreg y_tln x1 x2 i.f1, ll(0) `TOL'
efit c ex_texp0 truncreg y_texp, ll(0) `TOL'
efit c ex_tbeta0 truncreg y_tbeta, ll(0) ul(2) `TOL'
efit c ex_tbeta truncreg y_tbeta x1 x2 i.f1, ll(0) ul(2) `TOL'
efit c ex_tln_default truncreg y_tln x1 x2 i.f1, ll(0)

* ===================================================================== d  edge cases
efit d ed_ols regress ystar x1 x2 i.f1
efit d ed_nolim tobit ystar x1 x2 i.f1, `TOL'
efit d ed_outside tobit y2 x1 x2 i.f1, ll(-5) ul(10) `TOL'
efit d ed_above tobit y2 x1 x2 i.f1, ll(5) `TOL'
efit d ed_trunc_at truncreg yl x1 x2 i.f1, ll(0) `TOL'
efit d ed_trunc_beyond truncreg yt x1 x2 i.f1, ll(0.5) `TOL'
efit d ed_trunc_ul truncreg yt x1 x2 i.f1, ll(0) ul(1.5) `TOL'
efit d ed_heavy truncreg yt x1 x2 i.f1 if yt > 2, ll(2) `TOL'
efit d ed_heavy3 truncreg yt x1 x2 i.f1 if yt > 3, ll(3) `TOL'
efit d ed_collin tobit y2 x1 x2 x3 i.f1, ll(0) ul(2) `TOL'
efit d ed_collin_tr truncreg yt x1 x2 x3 i.f1, ll(0) `TOL'
efit d ed_negw tobit y2 x1 x2 i.f1 [pw = x1], ll(0) ul(2)
efit d ed_lgtu tobit y2 x1 x2 i.f1, ll(2) ul(0)
efit d ed_fw tobit y2 x1 x2 i.f1 [fw = cluster_id], ll(0) ul(2) `TOL'

* ===================================================================== e  statistics and tests
efit e st_scaled tobit y_s x1 x2 i.f1, ll(0) ul(0.02) `TOL'
estimates restore t_two
efit e st_ic estat ic
estimates restore t_two_pw
efit e st_ic_pw estat ic
estimates restore t_two_rob
efit e st_lrtest_rob lrtest t_two_rob t_left
estimates restore t_two
efit e st_gof estat gof
estimates restore t_two
efit e st_wald test x1 x2
estimates restore tr_left
efit e st_ic_tr estat ic
* Cragg's model, by parts: a probit for yl > 0 and a truncated regression on
* the rows with yl > 0; Tobit (t_left) is nested in it
efit e cragg_probit probit ypos x1 x2 i.f1, `TOL'
efit e cragg_trunc truncreg yl x1 x2 i.f1 if yl > 0, ll(0) `TOL'

* ------------------------------------------------------------------ save
save "`out'/t0_data.dta", replace
frame change res
compress
save "`out'/t0_stata_results.dta", replace
frame change default
display "Done: " c(current_date) " " c(current_time)
log close t0
