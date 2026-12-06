* 57_stata_tobit_edge.do
*
* Stata's tobit and truncreg in the Tobit and truncated regression analyses'
* edge cases (TOBIT_SPEC.md, Section 4, "Edge cases"; Section 5, test 4), and,
* for every case whose estimate exists (Section 1, "Existence"), the fit by
* the ml evaluator limml of 57a_stata_tobit_ml.do, the judged Stata reference.
* It runs once: its results file is a reference file, written without
* replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\57_stata_tobit_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do.
*
* Reads   validation/data/sim_tobit.dta and sim_truncated.dta (script 56), or
*         those in the folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/57_stata_tobit_edge.log
*         <refdir>/stata_limreg_edge_behavior.dta, <refdir> the folder named by
*         the environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log goes to the same folder when
*         RAIDERMETRICS_REF_DIR is set
*
* Every edge variable is a deterministic function of the data's columns and
* row order, except four draws from Stata seed 48261028 (TOBIT_SPEC.md,
* Section 4, "Seed blocks"), in this order: t_ln = 250 + exp(N(4, 1)),
* t_gam = 250 + Gamma(2, 50), t_beta = 250 + 750 Beta(0.5, 0.5), and the
* uniform of y_lr, drawn from N(250 + 200 x1, 50^2) truncated below at 250
* (z = -invnormal((1 - u) normal(-alpha)), stable when alpha is large).
* Block data records each edge variable's count and sum; block draws records
* the four draws row by row, since R cannot redraw Stata's numbers.
*
* Fits. tobit and truncreg at their default tolerances (tol "default") and at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) (tol "tight"); limml
* at the tight tolerances for the cases whose estimate exists. Model-based SEs
* unless marked. exists: 1 the estimate exists; 0 it does not; . a case the
* module rejects before fitting (TOBIT_SPEC.md, Section 3, "Rejections and
* Notices"). For an intercept-only truncated case, exists is decided here by
* the exact condition (the CV of y - 250 below 1; for (250, 1000), as R
* checks with the exponential family), recorded with it.
*
* Cases. Tobit on contrib_pct (c), limits 0 and 15 unless marked; Z0, Z15 the
* rows at 0 and at 15, U the rest, rk a row's place within its group:
*   f_lim       level 4 = the first 40 rows of Z0 [0]; f_lim_kept the fit
*               without them [1]
*   f_lim_up    level 4 = the first 40 rows of Z15 [0]; f_lim_up_kept [1]
*   f_rare      f_lim with the first row of U at level 4 [1]
*   x_cint      exp(x2) on Z0, 0 elsewhere [0]
*   comb        xa = x1 + exp(x2) on Z0 (x1 elsewhere), xb = x1 [0]
*   x_cpos      0 on Z0, exp(x1) elsewhere [1]
*   y_pf        min(max(1 + 2 x1 - 1.6 x2 + 1.2 Middle + 2.4 High, 0), 15),
*               no error: the uncensored rows fit exactly [0]
*   y_allc      0 everywhere; y_both 0 below 7.5, else 15 [. no_uncensored]
*   no_cens     limits -10 and 100 [1; the coefficients equal OLS]
*   beyond      limits 1 and 15 (values below the lower limit) [.]
*   order       limits 15 and 0 [.]
*   collinear   x3 = x1 + x2 placed last [1]; x1_miss x1 missing in rows
*               1-25 [1]; few_clust clusters g3, g5, g6 [1]
*   w_miss, w_zero, w_neg   weighted clustered (behavior) [.]; w_kept the
*               fit on the rows with a positive weight [1]
*   no_pred     no predictors: model-based, clustered, weighted clustered [1]
* Truncated regression on assets_k (a), truncated below at 250 unless marked:
*   t_ln0, t_gam0  the draws, intercept only [by the CV]
*   t_beta0     t_beta, intercept only, truncated to (250, 1000) [0, checked
*               by R]; t_beta_x the same with the predictors [0]
*   t_ln_x      t_ln with the predictors [0]
*   y_lr        with the predictors [1]; y_lr0 intercept only [by the CV]
*   beyond_trunc  the limit 300 (rows below it) [.]
*   at_limit    row 1 set to 250 [.]
*   heavy85, heavy97  the rows above the 301st and the 61st largest value,
*               truncated there [1]
*   collinear, x1_miss, few_clust, w_*, w_kept, no_pred as for Tobit
*
* Results file: one row per value, with the columns case, model (tobit,
* truncated), cmd (tobit, truncreg, limml), se_type, weights, tol, cluster,
* block, term, col, quantity, value (double) and strvalue. Blocks: msg (the
* lines a fit printed that are warnings, notes or errors, the counts of
* "(not concave)" and "(backed up)" iterations, and last_line after an
* error), fit (rc, exists, the e() scalars, omitted, rank_V, max_abs_b,
* max_se, seconds; after an error only if e(b) was posted), coef (r(table)'s
* b, se, z, pvalue, ll, ul; limml's in (b, ln sigma)), data and draws.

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
local target "`refdir'/stata_limreg_edge_behavior.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/57_stata_tobit_edge.log", replace text name(te)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
display "Tight tolerances: `TOL'; data folder `datadir'; reference folder `refdir'"
which tobit
which truncreg
do validation/57a_stata_tobit_ml.do

capture frame drop F_edge
frame create F_edge str16 case str10 model str8 cmd str8 se_type str8 weights str8 tol str10 cluster ///
    str6 block str40 term str40 col str24 quantity double value str244 strvalue

capture program drop setc
program define setc
    args case model cmd se wt tol cl
    global C_case "`case'"
    global C_model "`model'"
    global C_cmd "`cmd'"
    global C_se "`se'"
    global C_wt "`wt'"
    global C_tol "`tol'"
    global C_cl "`cl'"
end

capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_model") ("$C_cmd") ("$C_se") ("$C_wt") ("$C_tol") ("$C_cl") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* A term's name: the equation dropped; /lnsigma, /var(e.y), /sigma as
* "lnsigma"; factor levels as <level>.<factor>
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "lnsigma|var\(e\.|sigma") local nm "lnsigma"
    else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    if ustrregexm("`nm'", "^([0-9]+)[a-z]*\.(.+)$") local nm = ustrregexs(1) + "." + ustrregexs(2)
    return local name "`nm'"
end

capture program drop post_table
program define post_table
    args block T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            prow `block' "`r(name)'" "" `q' `=`T'[`i', `j']'
        }
    }
end

capture program drop emsgs
program define emsgs
    args file rc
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|negative|truncated\)|initial values|r\([0-9]+\);)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            prow msg "" "" line`k' . `"`macval(t)'"'
            display as text `"  message: `macval(t)'"'
        }
    }
    file close `fh'
    prow msg "" "" n_not_concave `nc'
    prow msg "" "" n_backed_up `bu'
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        prow msg "" "" last_line . `"`macval(last)'"'
    }
end

capture program drop rclear
program define rclear, rclass
    return clear
end

* Run the command after the classification (exists) under capture noisily
* and record it (script 45's efit)
capture program drop efit
program define efit
    gettoken exists 0 : 0
    display as text _n "==== $C_case ($C_model, $C_cmd, $C_se, $C_wt, $C_tol): `0'"
    tempfile msgfile
    tempname T B
    ereturn clear
    rclear
    timer clear 1
    timer on 1
    quietly log off te
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `T' = r(table)
    quietly log close msgs
    quietly log on te
    timer off 1
    quietly timer list 1
    prow fit "" "" seconds r(t1)
    prow fit "" "" rc `rc'
    prow fit "" "" exists `exists'
    emsgs "`msgfile'.log" `rc'
    erase "`msgfile'.log"
    if `rc' != 0 {
        display as text "  return code `rc'"
        capture confirm matrix e(b)
        local nob = _rc
        capture confirm matrix e(V)
        if `nob' | _rc | "`e(cmd)'" == "" exit
        prow fit "" "" posted_after_error 1
    }
    if missing(rownumb(`T', "b")) {
        quietly ereturn display
        matrix `T' = r(table)
    }
    matrix `B' = e(b)
    post_table coef `T'
    foreach s in N N_clust ll ll_0 chi2 df_m p rank converged ic std_gradient max_gradient polish_steps ml_rc ml_converged N_unc N_lc N_rc {
        prow fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce cmd crittype {
        prow fit "" "" `s' . "`e(`s')'"
    }
    local names : colfullnames `B'
    local omitted ""
    foreach t of local names {
        if ustrregexm("`t'", "(^|:)[0-9]*o\.") local omitted "`omitted' `t'"
    }
    local omitted = strtrim("`omitted'")
    prow fit "" "" omitted . "`omitted'"
    mata: V_ = st_matrix("e(V)"); st_numscalar("E_RANK_V", hasmissing(V_) ? -1 : rank(V_)); ///
        st_numscalar("E_MAXB", max(abs(st_matrix("e(b)")))); st_numscalar("E_MAXSE", max(sqrt(diagonal(V_))))
    prow fit "" "" rank_V scalar(E_RANK_V)
    prow fit "" "" max_abs_b scalar(E_MAXB)
    prow fit "" "" max_se scalar(E_MAXSE)
    display as text "  N = " e(N) ", converged = " e(converged) ", rank of e(V) = " scalar(E_RANK_V) " of " colsof(`B') ///
        ", max |b| = " %12.4g scalar(E_MAXB) "; ll = " %21.0g e(ll) "; omitted: `omitted'"
end

* The rows of the general form for limml: LO, HI (observation), TA, TB
* (truncation); missing infinite
capture program drop mkrows
program define mkrows
    args model y L U
    capture drop LO HI TA TB
    if "`model'" == "tobit" {
        quietly generate double LO = cond(!missing(`L') & `y' <= `L', ., cond(!missing(`U') & `y' >= `U', `U', `y'))
        quietly generate double HI = cond(!missing(`L') & `y' <= `L', `L', cond(!missing(`U') & `y' >= `U', ., `y'))
        quietly generate double TA = .
        quietly generate double TB = .
    }
    else {
        quietly generate double LO = `y'
        quietly generate double HI = `y'
        quietly generate double TA = `L'
        quietly generate double TB = `U'
    }
end

* The command at both tolerances and, when the estimate exists, limml.
* Arguments: model, case, exists, SE type (oim, robust, cluster), the weight
* variable ("-" for none), the cluster variable ("-" for none), the lower and
* upper limits ("." for none), then the varlist (outcome first) and an
* optional if.
capture program drop fcase
program define fcase
    gettoken model 0 : 0
    gettoken case 0 : 0
    gettoken ex 0 : 0
    gettoken se 0 : 0
    gettoken wv 0 : 0
    gettoken cl 0 : 0
    gettoken L 0 : 0
    gettoken U 0 : 0
    if "`wv'" == "-" local wv ""
    if "`cl'" == "-" local cl ""
    local wexp ""
    if "`wv'" != "" local wexp "[pweight = `wv']"
    local wlab = cond("`wv'" == "", "none", "`wv'")
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    local vars = strtrim("`0'")
    local ifin ""
    if ustrregexm("`vars'", "^(.*) (if .*)$") {
        local ifin = ustrregexs(2)
        local vars = ustrregexs(1)
    }
    local vce = cond("`se'" == "cluster", "vce(cluster `cl')", "vce(`se')")
    local lims ""
    if "`L'" != "." local lims "ll(`L')"
    if "`U'" != "." local lims "`lims' ul(`U')"
    local cmd = cond("`model'" == "tobit", "tobit", "truncreg")
    setc `case' `model' `cmd' `se' `wlab' default `cl'
    efit `ex' `cmd' `vars' `wexp' `ifin', `lims' `vce'
    setc `case' `model' `cmd' `se' `wlab' tight `cl'
    efit `ex' `cmd' `vars' `wexp' `ifin', `lims' `vce' `TOL'
    if "`ex'" == "1" {
        gettoken y : vars
        mkrows `model' `y' `L' `U'
        setc `case' `model' limml `se' `wlab' tight `cl'
        efit `ex' limml `vars' `wexp' `ifin', lo(LO) hi(HI) ta(TA) tb(TB) `vce' tolopts(`TOL')
    }
end

* ================================================================ Tobit
use "`datadir'/sim_tobit.dta", clear
rename contrib_pct c
generate long row = _n
generate byte grp = cond(c <= 0, 0, cond(c >= 15, 2, 1))
bysort grp (row): generate long rk = _n
sort row
generate byte fl = cond(grp == 0 & rk <= 40, 4, f1)
generate byte flu = cond(grp == 2 & rk <= 40, 4, f1)
generate byte fr = cond((grp == 0 & rk <= 40) | (grp == 1 & rk == 1), 4, f1)
generate double xc = cond(grp == 0, exp(x2), 0)
generate double xa = x1 + cond(grp == 0, exp(x2), 0)
generate double xb = x1
generate double xcp = cond(grp == 0, 0, exp(x1))
generate double y_pf = min(max(1 + 2 * x1 - 1.6 * x2 + 1.2 * (f1 == 2) + 2.4 * (f1 == 3), 0), 15)
generate double y_allc = 0
generate double y_both = cond(c < 7.5, 0, 15)
generate double x1_miss = cond(row <= 25, ., x1)
generate double x3 = x1 + x2
generate byte g3 = 1 + mod(cluster_id, 3)
generate byte g5 = 1 + mod(cluster_id, 5)
generate byte g6 = 1 + mod(cluster_id, 6)
generate double w_miss = cond(inrange(row, 26, 45), ., w)
generate double w_zero = cond(inrange(row, 46, 65), 0, w)
generate double w_neg = cond(inrange(row, 66, 85), -w, w)
generate double w_all = cond(inrange(row, 26, 45), ., cond(inrange(row, 46, 65), 0, cond(inrange(row, 66, 85), -w, w)))
setc data tobit none none none none ""
foreach v in c fl flu fr xc xa xb xcp y_pf y_both x1_miss x3 g3 g5 g6 w_miss w_zero w_neg w_all {
    quietly summarize `v'
    prow data "`v'" "" n r(N)
    prow data "`v'" "" sum r(sum)
}
tabulate fl grp
fcase tobit f_lim 0 oim - - 0 15 c x1 x2 i.fl
fcase tobit f_lim_kept 1 oim - - 0 15 c x1 x2 i.fl if fl != 4
fcase tobit f_lim_up 0 oim - - 0 15 c x1 x2 i.flu
fcase tobit f_lim_up_kept 1 oim - - 0 15 c x1 x2 i.flu if flu != 4
fcase tobit f_rare 1 oim - - 0 15 c x1 x2 i.fr
fcase tobit x_cint 0 oim - - 0 15 c xc x1 x2 i.f1
fcase tobit comb 0 oim - - 0 15 c xa xb x2 i.f1
fcase tobit x_cpos 1 oim - - 0 15 c xcp x1 x2 i.f1
fcase tobit y_pf 0 oim - - 0 15 y_pf x1 x2 i.f1
fcase tobit y_allc . oim - - 0 15 y_allc x1 x2 i.f1
fcase tobit y_both . oim - - 0 15 y_both x1 x2 i.f1
fcase tobit no_cens 1 oim - - -10 100 c x1 x2 i.f1
setc no_cens_ols tobit regress oim none default ""
efit 1 regress c x1 x2 i.f1
fcase tobit beyond . oim - - 1 15 c x1 x2 i.f1
setc order tobit tobit oim none default ""
efit . tobit c x1 x2 i.f1, ll(15) ul(0)
fcase tobit collinear 1 oim - - 0 15 c x1 x2 i.f1 x3
fcase tobit x1_miss 1 oim - - 0 15 c x1_miss x2 i.f1
foreach g in g3 g5 g6 {
    fcase tobit few_clust 1 cluster - `g' 0 15 c x1 x2 i.f1
}
foreach v in w_miss w_zero w_neg {
    setc `v' tobit tobit cluster `v' default cluster_id
    efit . tobit c x1 x2 i.f1 [pweight = `v'], ll(0) ul(15) vce(cluster cluster_id)
}
fcase tobit w_kept 1 cluster w cluster_id 0 15 c x1 x2 i.f1 if w_all > 0 & !missing(w_all)
fcase tobit no_pred 1 oim - - 0 15 c
fcase tobit no_pred 1 cluster - cluster_id 0 15 c
fcase tobit no_pred 1 cluster w cluster_id 0 15 c

* ================================================================ truncated
use "`datadir'/sim_truncated.dta", clear
rename assets_k a
generate long row = _n
set seed 48261028
generate double t_ln = 250 + exp(rnormal(4, 1))
generate double t_gam = 250 + rgamma(2, 50)
generate double t_beta = 250 + 750 * rbeta(0.5, 0.5)
generate double ulr = runiform()
generate double mu_lr = 250 + 200 * x1
generate double y_lr = mu_lr + 50 * (-invnormal((1 - ulr) * normal(-(250 - mu_lr) / 50)))
assert !missing(t_ln, t_gam, t_beta, y_lr) & t_ln > 250 & t_gam > 250 & t_beta > 250 & t_beta < 1000 & y_lr > 250
* the intercept-only condition (del Castillo 1994): the CV of y - 250, n denominator
foreach v in t_ln t_gam y_lr {
    tempvar z
    quietly generate double `z' = `v' - 250
    quietly summarize `z'
    local cv_`v' = sqrt(r(Var) * (r(N) - 1) / r(N)) / r(mean)
    local ex_`v' = cond(`cv_`v'' < 1, 1, 0)
    display "CV of `v' - 250: " %10.6f `cv_`v'' " -> exists " `ex_`v''
    drop `z'
}
generate double y_at = cond(row == 1, 250, a)
gsort -a
local cut85 = a[301]
local cut97 = a[61]
sort row
display "cuts: " %21.0g `cut85' " " %21.0g `cut97'
generate double x1_miss = cond(row <= 25, ., x1)
generate double x3 = x1 + x2
generate byte g3 = 1 + mod(cluster_id, 3)
generate byte g5 = 1 + mod(cluster_id, 5)
generate byte g6 = 1 + mod(cluster_id, 6)
generate double w_miss = cond(inrange(row, 26, 45), ., w)
generate double w_zero = cond(inrange(row, 46, 65), 0, w)
generate double w_neg = cond(inrange(row, 66, 85), -w, w)
generate double w_all = cond(inrange(row, 26, 45), ., cond(inrange(row, 46, 65), 0, cond(inrange(row, 66, 85), -w, w)))
setc data truncated none none none none ""
foreach v in a t_ln t_gam t_beta y_lr y_at x1_miss x3 g3 g5 g6 w_miss w_zero w_neg w_all {
    quietly summarize `v'
    prow data "`v'" "" n r(N)
    prow data "`v'" "" sum r(sum)
}
foreach v in t_ln t_gam y_lr {
    prow data "`v'" "" cv `cv_`v''
}
prow data cut85 "" value `cut85'
prow data cut97 "" value `cut97'
forvalues i = 1/`=_N' {
    prow draws "`i'" "" t_ln `=t_ln[`i']'
    prow draws "`i'" "" t_gam `=t_gam[`i']'
    prow draws "`i'" "" t_beta `=t_beta[`i']'
    prow draws "`i'" "" y_lr `=y_lr[`i']'
}
fcase truncated t_ln0 `ex_t_ln' oim - - 250 . t_ln
fcase truncated t_gam0 `ex_t_gam' oim - - 250 . t_gam
fcase truncated t_beta0 0 oim - - 250 1000 t_beta
fcase truncated t_beta_x 0 oim - - 250 1000 t_beta x1 x2 i.f1
fcase truncated t_ln_x 0 oim - - 250 . t_ln x1 x2 i.f1
fcase truncated y_lr 1 oim - - 250 . y_lr x1 x2 i.f1
fcase truncated y_lr0 `ex_y_lr' oim - - 250 . y_lr
fcase truncated beyond_trunc . oim - - 300 . a x1 x2 i.f1
fcase truncated at_limit . oim - - 250 . y_at x1 x2 i.f1
fcase truncated heavy85 1 oim - - `cut85' . a x1 x2 i.f1 if a > `cut85'
fcase truncated heavy97 1 oim - - `cut97' . a x1 x2 i.f1 if a > `cut97'
fcase truncated collinear 1 oim - - 250 . a x1 x2 i.f1 x3
fcase truncated x1_miss 1 oim - - 250 . a x1_miss x2 i.f1
foreach g in g3 g5 g6 {
    fcase truncated few_clust 1 cluster - `g' 250 . a x1 x2 i.f1
}
foreach v in w_miss w_zero w_neg {
    setc `v' truncated truncreg cluster `v' default cluster_id
    efit . truncreg a x1 x2 i.f1 [pweight = `v'], ll(250) vce(cluster cluster_id)
}
fcase truncated w_kept 1 cluster w cluster_id 250 . a x1 x2 i.f1 if w_all > 0 & !missing(w_all)
fcase truncated no_pred 1 oim - - 250 . a
fcase truncated no_pred 1 cluster - cluster_id 250 . a
fcase truncated no_pred 1 cluster w cluster_id 250 . a

frame F_edge {
    compress
    save "`target'"
}
display as text "wrote `target'"
display as text _n "Done: " c(current_date) " " c(current_time)
log close te
