* c0_stata_count.do
*
* Exploratory, for the count regression analysis (COUNT_SPEC.md, Phase C0):
* how Stata's -poisson- and -nbreg- (NB2, its default, and NB1,
* dispersion(constant)) parameterize the models; their OIM, robust and
* cluster variances; exposure and offset; incidence-rate ratios; margins
* (AMEs, MEMs, Pr(y = k)); the LR test of alpha = 0; estat gof and estat ic;
* what they do with a non-integer, negative or all-zero outcome, with zero or
* negative exposure, with an MLE that does not exist (Santos Silva and
* Tenreyro 2010), with alpha at its boundary, underdispersion, collinearity,
* overflow of exp(xb), probability weights and clustering. Nothing it writes
* is a reference file. It writes only to the folder named by the environment
* variable C0_OUT, which must be set and lie outside the repository.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   $env:C0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\c0_work"
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\exploration\c0_stata_count.do'
*     -WorkingDirectory <repository root> -Wait
* The batch log, c0_stata_count.log in the repository root, is scanned and
* deleted as CONVENTIONS 7 says.
*
* Add-ons: none (poisson, nbreg, glm, margins and estat are Stata's own).
*
* Reads   validation/data/sim_ols_pw.dta
* Writes  <C0_OUT>/c0_stata_count_run.log    this script's own log
*         <C0_OUT>/c0_data.dta               the data with the drawn outcomes
*                                            and the edge variables
*         <C0_OUT>/c0_stata_results.dta      long form: part, case, quantity,
*                                            term, value, strvalue
*
* The outcomes, on the x1, x2, f1, cluster_id and w of sim_ols_pw (2,000
* rows, 40 clusters), with an exposure expo = 0.5 + 1.5 u (u uniform: years
* at risk) and the mean mu = expo exp(0.4 x1 - 0.3 x2 + 0.3 Middle + 0.6 High):
*   y_p    Poisson(mu)
*   y_nb2  Poisson(mu g c_g), g ~ Gamma(1/0.8, 0.8) (NB2, alpha = 0.8) and a
*          cluster factor c_g = exp(0.3 a_g - 0.045), a_g ~ N(0, 1), whose mean
*          is 1, so E(y | x) = mu holds and rows within a cluster correlate
*   y_nb1  Poisson(h), h ~ Gamma(mu/1.5, 1.5) (NB1, delta = 1.5:
*          Var = mu (1 + delta))
*   y_und  Binomial(5, min(mu/5, 0.9)), underdispersed (Var < mean)
*   y_half y_nb2 / 2, non-integer in the rows where y_nb2 is odd
* Seed (Stata's generator): 41261027, above every seed in use (the largest,
* R 40861527 and Stata 36261099; FRACTIONAL_SPEC.md, Section 4, "Seed
* blocks"); the edge variables are deterministic.
*
* Parts
*   a  Poisson: estimates; OIM, robust and cluster variances (the multipliers
*      recomputed in Mata); exposure against offset; IRRs; AMEs, MEMs,
*      predicted counts and Pr(y = k); a non-integer outcome
*   b  NB2 and NB1: estimates, ln alpha (ln delta), the LR test of alpha = 0
*      and its boundary p-value, robust and cluster variances, margins
*   c  existence of the MLE: the cases of COUNT_SPEC Section 1
*   d  edge cases
*   e  fit statistics: e(r2_p), estat ic, estat gof, lrtest, each under OIM,
*      robust, cluster and probability weights

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local out : env C0_OUT
if "`out'" == "" {
    display as error "C0_OUT is not set"
    exit 198
}
local out = subinstr("`out'", "\", "/", .)
capture mkdir "`out'"
capture log close _all
log using "`out'/c0_stata_count_run.log", replace text name(c0)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
which poisson
which nbreg
which glm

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
    foreach s in N N_clust ll ll_0 ll_c chi2 chi2_c df_m p r2_p rank ic converged alpha delta k {
        capture rp `part' `case' `s' "" e(`s')
    }
    foreach s in cmd vce vcetype chi2type chi2_ct wtype crittype dispers offset {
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|does not vary|responsible|negative|r\([0-9]+\);|LR test|chibar2)") {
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
    local post = inlist("`w1'", "estat", "lrtest")
    if !`post' ereturn clear
    timer clear 1
    timer on 1
    quietly log off c0
    quietly log using "`mf'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    * r() of a postestimation command, kept before anything else replaces it
    tempname S
    local hasS = 0
    if `post' {
        foreach s in chi2_d p_d chi2_p p_p chi2 p df {
            capture frame post res ("`part'") ("`case'") ("r_`s'") ("") (r(`s')) ("")
        }
        capture matrix `S' = r(S)
        local hasS = !_rc
    }
    quietly log close msgs
    quietly log on c0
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
    mata: c0_info("`b'", "`V'")
    rp `part' `case' maxabsb "" c0_maxb
    rp `part' `case' n_bad_var "" c0_nbad
    rp `part' `case' n_zero_var "" c0_nzero
    rp `part' `case' rank_V "" c0_rank
    display as text "  N " e(N) ", ll " %20.0g e(ll) ", converged " e(converged) ", iterations " e(ic) ", max|b| " %12.0g c0_maxb ", missing variances " c0_nbad ", zero " c0_nzero ", rank(V) " c0_rank
end

* margins after the stored estimates `est': r(b), r(V) and r(at), as case
* <est>_m_<name>
capture program drop rmarg
program define rmarg
    args part est name spec
    tempname T
    estimates restore `est'
    margins `spec'
    matrix `T' = r(b)
    rmat `part' `est'_m_`name' b `T'
    matrix `T' = r(V)
    rmat `part' `est'_m_`name' V `T'
    capture matrix `T' = r(at)
    if !_rc rmat `part' `est'_m_`name' at `T'
end

mata:
void c0_info(string scalar bn, string scalar vn)
{
    real matrix b, V
    real colvector d
    b = st_matrix(bn)
    V = st_matrix(vn)
    d = diagonal(V)
    st_numscalar("c0_maxb", max(abs(b)))
    st_numscalar("c0_nbad", sum(d :>= .))
    st_numscalar("c0_nzero", sum(d :== 0))
    st_numscalar("c0_rank", hasmissing(V) ? -1 : rank(V))
}
end

* ------------------------------------------------------------------ data
use validation/data/sim_ols_pw.dta, clear
assert _N == 2000
gen long row = _n
set seed 41261027
gen double expo = 0.5 + 1.5 * runiform()
gen double lnexpo = ln(expo)
* one a_g per cluster, drawn in cluster order after the exposure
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
gen double mu = expo * exp(0.4 * x1 - 0.3 * x2 + 0.3 * d2 + 0.6 * d3)
gen double g = rgamma(1 / 0.8, 0.8)
gen double cg = exp(0.3 * a_g - 0.045)
gen long y_p = rpoisson(mu)
gen long y_nb2 = rpoisson(mu * g * cg)
gen double h = rgamma(mu / 1.5, 1.5)
gen long y_nb1 = rpoisson(h)
gen long y_und = rbinomial(5, min(mu / 5, 0.9))
gen double y_half = y_nb2 / 2
summarize mu y_p y_nb2 y_nb1 y_und y_half expo
foreach v in y_p y_nb2 y_nb1 y_und {
    quietly count if `v' == 0
    rp data "" zeros `v' r(N)
    quietly summarize `v'
    rp data "" mean `v' r(mean)
    rp data "" var `v' r(Var)
    rp data "" max `v' r(max)
}
quietly count if y_half != floor(y_half)
rp data "" nonint y_half r(N)

* ------------------------------------------------------------------ edge variables (deterministic, from y_nb2 and row order)
* f_zero: level 4, the first 40 rows with y_nb2 = 0
gen byte iz = y_nb2 == 0
gen long zrank = sum(iz)
gen byte f_zero = f1
replace f_zero = 4 if iz & zrank <= 40
* f_rare: f_zero plus one row with y_nb2 > 0 (the first such row)
gen long prank = sum(!iz)
gen byte f_rare = f_zero
replace f_rare = 4 if !iz & prank == 1
* x_zero_int: exp(x2) on the rows at 0, 0 on the rows with y > 0
gen double x_zint = cond(iz, exp(x2), 0)
* x_zero_pos: 0 on the rows at 0, exp(x1) on the rows with y > 0
gen double x_zpos = cond(iz, 0, exp(x1))
* x_twoside: 0 on the rows with y > 0, x2 (both signs) on the rows at 0
gen double x_two = cond(iz, x2, 0)
* comb: xa - xb = s, s = 0 on the rows with y > 0 and exp(x2) on the rows at 0
gen double xa = x1 + cond(iz, exp(x2), 0)
gen double xb = x1
* comb1: comb with the first row with y > 0 at s = 0.5
gen double xa1 = xa + cond(!iz & prank == 1, 0.5, 0)
* f_zero2: two levels, 4 (the first 40 zeros) and 5 (the next 40 zeros)
gen byte f_two = f_zero
replace f_two = 5 if iz & zrank > 40 & zrank <= 80
* collinear: x3 = 2 x1 - x2
gen double x3 = 2 * x1 - x2
* outcomes for the edge cases
gen byte y_zero = 0
gen long y_neg = y_nb2
replace y_neg = -1 in 1
gen byte y_bin = y_nb2 > 0
gen double y_big = y_nb2 + 1e9
gen long y_huge = y_nb2 * 1000000
gen double expo0 = expo
replace expo0 = 0 in 1
gen double exponeg = expo
replace exponeg = -1 in 1
gen double x1k = x1 * 1000
foreach v in f_zero f_rare iz x_zint x_zpos x_two xa xa1 f_two {
    quietly summarize `v'
    rp data "" sum `v' r(sum)
}
compress
save "`out'/c0_data.dta", replace

* =================================================================== a  Poisson
local X "x1 x2 i.f1"
efit a pois_oim poisson y_nb2 `X', exposure(expo) nolog `TOL'
estimates store pois_oim
* the IRRs and r(table) as poisson, irr shows them
poisson, irr
tempname T
matrix `T' = r(table)
rmat a pois_irr table `T'
* offset instead of exposure
efit a pois_offset poisson y_nb2 `X', offset(lnexpo) nolog `TOL'
estimates restore pois_oim
* predictions: n (with exposure), ir (without), xb, Pr(y = k)
predict double p_n, n
predict double p_ir, ir
predict double p_xb, xb
predict double p_pr0, pr(0)
predict double p_pr1, pr(1)
predict double p_pr2, pr(2)
predict double p_ge3, pr(3, .)
foreach v in p_n p_ir p_xb p_pr0 p_pr1 p_pr2 p_ge3 {
    quietly summarize `v'
    rp a pois_pred mean `v' r(mean)
    rp a pois_pred row1 `v' `v'[1]
    rp a pois_pred row2 `v' `v'[2]
}
* margins: AMEs, MEMs, predictive margins, average Pr(y = k)
rmarg a pois_oim ame ", dydx(*)"
rmarg a pois_oim mem ", dydx(*) atmeans"
rmarg a pois_oim pm_f1 "f1"
rmarg a pois_oim apr0 ", predict(pr(0))"
rmarg a pois_oim apr1 ", predict(pr(1))"
rmarg a pois_oim air ", predict(ir)"
rmarg a pois_oim ame_ir ", dydx(*) predict(ir)"
* estat ic and gof under OIM
estimates restore pois_oim
estat ic
matrix `T' = r(S)
rmat e pois_oim estat_ic `T'
estat gof
foreach s in deviance chi2_d p_d chi2_p p_p df {
    rp e pois_oim gof_`s' "" r(`s')
}
* robust and cluster
efit a pois_rob poisson y_nb2 `X', exposure(expo) vce(robust) nolog `TOL'
estimates store pois_rob
rmarg a pois_rob ame ", dydx(*)"
rmarg a pois_rob mem ", dydx(*) atmeans"
rmarg a pois_rob apr0 ", predict(pr(0))"
efit a pois_cl poisson y_nb2 `X', exposure(expo) vce(cluster cluster_id) nolog `TOL'
estimates store pois_cl
* the multipliers in Mata: V_rob = n/(n-1) H^-1 S'S H^-1; V_cl = G/(G-1) ...
estimates restore pois_oim
tempname Voim
matrix `Voim' = e(V)
mata:
    st_view(Xd = ., ., ("x1", "x2", "d2", "d3"))
    Xm = (Xd, J(rows(Xd), 1, 1))
    y = st_data(., "y_nb2")
    lne = st_data(., "lnexpo")
    cl = st_data(., "cluster_id")
    bb = st_matrix("e(b)")
    bb = (bb[1], bb[2], bb[4], bb[5], bb[6])'
    m = exp(Xm * bb + lne)
    H = cross(Xm, m, Xm)
    Hi = invsym(H)
    S = Xm :* (y - m)
    n = rows(Xm)
    Vrob = n / (n - 1) * Hi * cross(S, S) * Hi
    o = order(cl, 1)
    info = panelsetup(cl[o], 1)
    Sg = panelsum(S[o, .], info)
    G = rows(info)
    Vcl = G / (G - 1) * Hi * cross(Sg, Sg) * Hi
    st_numscalar("c0_G", G)
    st_matrix("c0_Vrob_mata", Vrob)
    st_matrix("c0_Vcl_mata", Vcl)
    st_matrix("c0_Voim_mata", Hi)
end
foreach c in pois_rob pois_cl pois_oim {
    estimates restore `c'
    * Stata's order x1 x2 1b.f1 2.f1 3.f1 _cons; Mata's x1 x2 d2 d3 _cons
    local m = cond("`c'" == "pois_rob", "c0_Vrob_mata", cond("`c'" == "pois_cl", "c0_Vcl_mata", "c0_Voim_mata"))
    mata: st_numscalar("c0_mr", mreldif(st_matrix("e(V)")[(1, 2, 4, 5, 6), (1, 2, 4, 5, 6)], st_matrix("`m'")))
    rp a `c' mreldif_mata "" c0_mr
}
rp a pois_cl G "" c0_G
* a non-integer outcome
efit a pois_half poisson y_half `X', exposure(expo) nolog `TOL'
efit a nb2_half nbreg y_half `X', exposure(expo) nolog `TOL'
efit a glm_pois_half glm y_half `X', family(poisson) exposure(expo) nolog `TOL'

* =================================================================== b  NB2 and NB1
efit b nb2_oim nbreg y_nb2 `X', exposure(expo) nolog `TOL'
estimates store nb2_oim
rp b nb2_oim lr_alpha_p_boundary "" "0.5 * chi2tail(1, e(chi2_c))"
rp b nb2_oim lr_alpha_p_naive "" "chi2tail(1, e(chi2_c))"
nbreg, irr
matrix `T' = r(table)
rmat b nb2_irr table `T'
rmarg b nb2_oim ame ", dydx(*)"
rmarg b nb2_oim mem ", dydx(*) atmeans"
rmarg b nb2_oim apr0 ", predict(pr(0))"
estimates restore nb2_oim
predict double nb_pr0, pr(0)
predict double nb_n, n
foreach v in nb_pr0 nb_n {
    quietly summarize `v'
    rp b nb2_pred mean `v' r(mean)
    rp b nb2_pred row1 `v' `v'[1]
}
estat ic
matrix `T' = r(S)
rmat e nb2_oim estat_ic `T'
efit b nb2_rob nbreg y_nb2 `X', exposure(expo) vce(robust) nolog `TOL'
efit b nb2_cl nbreg y_nb2 `X', exposure(expo) vce(cluster cluster_id) nolog `TOL'
efit b nb2_cons nbreg y_nb2, exposure(expo) nolog `TOL'
* NB1 on its own outcome and on y_nb2
efit b nb1_oim nbreg y_nb1 `X', exposure(expo) dispersion(constant) nolog `TOL'
rp b nb1_oim lr_alpha_p_boundary "" "0.5 * chi2tail(1, e(chi2_c))"
efit b nb1_rob nbreg y_nb1 `X', exposure(expo) dispersion(constant) vce(robust) nolog `TOL'
efit b nb2_on_nb1 nbreg y_nb1 `X', exposure(expo) nolog `TOL'
efit b nb1_on_nb2 nbreg y_nb2 `X', exposure(expo) dispersion(constant) nolog `TOL'
efit b pois_on_nb1 poisson y_nb1 `X', exposure(expo) nolog `TOL'
* glm, family(nbinomial ml) as a cross-check of NB2 (Stata 19)
efit b glm_nbml glm y_nb2 `X', family(nbinomial ml) exposure(expo) nolog `TOL'
* Stata's default tolerances against the tight fits
efit b nb2_default nbreg y_nb2 `X', exposure(expo) nolog
efit b pois_default poisson y_nb2 `X', exposure(expo) nolog

* =================================================================== c  existence of the MLE
foreach cmdn in poisson nbreg {
    local s = cond("`cmdn'" == "poisson", "p", "nb")
    efit c `s'_f_zero `cmdn' y_nb2 x1 x2 i.f_zero, exposure(expo) nolog
    efit c `s'_f_zero_tight `cmdn' y_nb2 x1 x2 i.f_zero, exposure(expo) nolog `TOL'
    efit c `s'_f_zero_drop `cmdn' y_nb2 x1 x2 i.f_zero if f_zero != 4, exposure(expo) nolog `TOL'
    efit c `s'_f_two `cmdn' y_nb2 x1 x2 i.f_two, exposure(expo) nolog
    efit c `s'_f_rare `cmdn' y_nb2 x1 x2 i.f_rare, exposure(expo) nolog `TOL'
    efit c `s'_x_zint `cmdn' y_nb2 `X' x_zint, exposure(expo) nolog
    efit c `s'_x_zint_tight `cmdn' y_nb2 `X' x_zint, exposure(expo) nolog `TOL'
    efit c `s'_x_zpos `cmdn' y_nb2 `X' x_zpos, exposure(expo) nolog `TOL'
    efit c `s'_x_two `cmdn' y_nb2 `X' x_two, exposure(expo) nolog `TOL'
    efit c `s'_comb `cmdn' y_nb2 xa xb x2 i.f1, exposure(expo) nolog
    efit c `s'_comb1 `cmdn' y_nb2 xa1 xb x2 i.f1, exposure(expo) nolog `TOL'
}
* glm, family(poisson) on the same cases (IRLS, a different optimizer)
efit c glm_f_zero glm y_nb2 x1 x2 i.f_zero, family(poisson) exposure(expo) nolog
efit c glm_x_zint glm y_nb2 `X' x_zint, family(poisson) exposure(expo) nolog
efit c glm_comb glm y_nb2 xa xb x2 i.f1, family(poisson) exposure(expo) nolog
* nc1 and nc2: one extra row, a copy of row 1 with y = 0 and x1 = -2000
* (fitted value numerically 0) or +2000 (exp(xb) overflows at the start)
preserve
expand 2 in 1
replace y_nb2 = 0 in l
replace x1 = -2000 in l
efit c p_nc1 poisson y_nb2 `X', exposure(expo) nolog `TOL'
efit c nb_nc1 nbreg y_nb2 `X', exposure(expo) nolog `TOL'
replace x1 = 2000 in l
efit c p_nc2 poisson y_nb2 `X', exposure(expo) nolog `TOL'
efit c nb_nc2 nbreg y_nb2 `X', exposure(expo) nolog `TOL'
restore

* =================================================================== d  edge cases
efit d p_allzero poisson y_zero `X', exposure(expo) nolog
efit d nb_allzero nbreg y_zero `X', exposure(expo) nolog
efit d p_neg poisson y_neg `X', exposure(expo) nolog
efit d nb_neg nbreg y_neg `X', exposure(expo) nolog
efit d p_bin poisson y_bin `X', exposure(expo) nolog `TOL'
efit d nb_bin nbreg y_bin `X', exposure(expo) nolog `TOL'
efit d p_big poisson y_big `X', exposure(expo) nolog `TOL'
efit d nb_big nbreg y_big `X', exposure(expo) nolog `TOL'
efit d p_huge poisson y_huge `X', exposure(expo) nolog `TOL'
efit d nb_huge nbreg y_huge `X', exposure(expo) nolog `TOL'
efit d p_x1k poisson y_nb2 x1k x2 i.f1, exposure(expo) nolog `TOL'
efit d p_expo0 poisson y_nb2 `X', exposure(expo0) nolog
efit d p_exponeg poisson y_nb2 `X', exposure(exponeg) nolog
efit d nb_expo0 nbreg y_nb2 `X', exposure(expo0) nolog
gen double lnexpo0 = ln(expo0)
efit d p_offset_lnexpo0 poisson y_nb2 `X', offset(lnexpo0) nolog
efit d p_expo_and_offset poisson y_nb2 `X', exposure(expo) offset(lnexpo) nolog
* alpha near 0: NB2 on Poisson data, NB2 and NB1 on underdispersed data
efit d nb2_on_pois nbreg y_p `X', exposure(expo) nolog `TOL'
rp d nb2_on_pois lr_alpha_p_boundary "" "0.5 * chi2tail(1, e(chi2_c))"
efit d nb2_on_pois_default nbreg y_p `X', exposure(expo) nolog
efit d nb2_under nbreg y_und `X', exposure(expo) nolog
efit d nb2_under_tight nbreg y_und `X', exposure(expo) nolog `TOL'
efit d nb1_under nbreg y_und `X', exposure(expo) dispersion(constant) nolog
efit d p_under poisson y_und `X', exposure(expo) nolog `TOL'
estat gof
foreach s in chi2_d p_d chi2_p p_p df {
    rp d p_under gof_`s' "" r(`s')
}
* collinear
efit d p_collin poisson y_nb2 x1 x2 x3 i.f1, exposure(expo) nolog `TOL'
efit d nb_collin nbreg y_nb2 x1 x2 x3 i.f1, exposure(expo) nolog `TOL'
* few distinct values: y in {0, 1, 2}
gen byte y_012 = min(y_nb2, 2)
efit d p_012 poisson y_012 `X', exposure(expo) nolog `TOL'
efit d nb_012 nbreg y_012 `X', exposure(expo) nolog `TOL'

* =================================================================== e  fit statistics and tests
* probability weights
efit e pois_pw poisson y_nb2 `X' [pweight = w], exposure(expo) nolog `TOL'
estimates store pois_pw
foreach t in "estat gof" "estat ic" "lrtest pois_pw pois_oim" "lrtest pois_pw pois_oim, force" {
    local nm = strtoname("`t'")
    estimates restore pois_pw
    efit e pw_`nm' `t'
}
efit e pois_pw_cl poisson y_nb2 `X' [pweight = w], exposure(expo) vce(cluster cluster_id) nolog `TOL'
efit e nb2_pw nbreg y_nb2 `X' [pweight = w], exposure(expo) nolog `TOL'
efit e nb2_pw_cl nbreg y_nb2 `X' [pweight = w], exposure(expo) vce(cluster cluster_id) nolog `TOL'
* robust and cluster: gof, ic, lrtest
foreach c in pois_rob pois_cl {
    foreach t in "estat gof" "estat ic" "lrtest `c' pois_oim" {
        local nm = strtoname("`t'")
        estimates restore `c'
        efit e `c'_`nm' `t'
    }
}
* the LR test of alpha against an explicit lrtest of nbreg against poisson
estimates restore nb2_oim
efit e lr_nb_pois lrtest nb2_oim pois_oim
efit e lr_nb_pois_force lrtest nb2_oim pois_oim, force
* e(r2_p) and e(ll_0) for poisson and nbreg (NB's ll_0: the constant-only NB)
foreach c in pois_oim nb2_oim pois_pw {
    estimates restore `c'
    rp e `c' r2_p "" e(r2_p)
    rp e `c' ll_0 "" e(ll_0)
    rp e `c' ll "" e(ll)
}

* ------------------------------------------------------------------ save
frame res {
    compress
    save "`out'/c0_stata_results.dta", replace
    display "results: " _N " rows"
}
display "done " c(current_date) " " c(current_time)
log close c0
