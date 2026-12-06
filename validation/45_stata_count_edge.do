* 45_stata_count_edge.do
*
* Stata's poisson and nbreg in the count regression analyses' edge cases
* (COUNT_SPEC.md, Section 4, "Edge cases"; Section 5, test 4), and, for every
* case whose estimate exists (Section 1, "Existence of the MLE"), the fit by
* the ml evaluator cntml of 45a_stata_count_ml.do (FD3's approach). It runs
* once: its results file is a reference file, written without replace, and
* never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\45_stata_count_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. cntml is defined by validation/45a_stata_count_ml.do.
*
* Reads   validation/data/sim_count.dta (written by script 44)
* Writes  validation/output/45_stata_count_edge.log
*         <refdir>/stata_countreg_edge_behavior.dta, <refdir> the folder named
*         by the environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log goes to the same folder
*         when RAIDERMETRICS_REF_DIR is set
*
* Every edge variable is a deterministic function of the data's columns and
* row order, except y_pois (a Poisson draw, seed 41261028; COUNT_SPEC.md,
* Section 4, "Seed blocks"); block data records each one's count and sum.
*
* Fits. poisson and nbreg: at their default tolerances (tol "default":
* Stata's behavior as a user meets it), and at tolerance(1e-14)
* ltolerance(1e-14) nrtolerance(1e-14) (tol "tight"); cntml at the tight
* tolerances (tol "tight") for the model's cases whose estimate exists.
* Every fit with the exposure months_observed unless marked; standard errors
* the analyses' defaults (Poisson robust, NB2 model-based) unless marked.
* Each fit's iteration log goes only to a temporary log, read for its
* messages and counts.
*
* exists: 1 the estimate exists; 0 it does not (infinite); 2 NB2's maximum
* lies at alpha = 0, so the module reports the Poisson fit (COUNT_SPEC.md,
* CD9): cntml's NB2 is not run, and poisson and cntml's Poisson are fitted
* with the NB2 analysis's SEs (rows with model poisson or cntml and family
* nb2); . a case the module rejects.
*
* Cases (Z, P: the rows with y = 0 and y > 0; rk a row's place among them)
*   Existence
*     f_zero      level 4 = the first 40 rows at 0 [infinite]; f_zero_kept the
*                 fit without them (the module's result) [exists]
*     f_two       level 4 = the first 40 rows at 0, level 5 the next 40
*                 [infinite]; f_two_kept [exists]
*     f_ref       level 0 (the reference) = the first 40 rows at 0 [infinite];
*                 f_ref_kept [exists]
*     f_rare      f_zero with the first row with y > 0 at level 4 [exists]
*     x_zint      exp(x2) on Z, 0 on P [infinite]
*     x_zpos      0 on Z, exp(x1) on P [exists]
*     x_two       x2 on Z (both signs), 0 on P [exists]
*     comb        xa = x1 + exp(x2) on Z (x1 on P), xb = x1 [infinite]
*     comb1       comb with the first row of P at xa = x1 + 0.5 [exists]
*     nc1, nc2    row 1 repeated last with y = 0 and x1 = -2000 (+2000) [exists]
*   The outcome
*     y_neg       row 1 at -1 (rejected); y_zero all 0 (rejected)
*     y_half      y/2, non-integer [Poisson exists; NB2 rejected]
*     y_bin       1(y > 0); y_012 min(y, 2) [Poisson exists; NB2 at alpha = 0]
*     y_big       y + 1e9; y_huge y x 1e6 [exists]
*     y_det       floor(mu + 0.5), mu the design mean of script 44 (deterministic,
*                 underdispersed) [Poisson exists; NB2 at alpha = 0]
*     y_pois      rpoisson(mu), seed 41261028 [exists; NB2's alpha decided by R]
*   Exposure and offset
*     expo0, exponeg   row 1's exposure 0, -1 (rejected)
*     expo_miss   the exposure missing in rows 1-25 [exists]
*     both        exposure() and offset() together (rejected)
*     offset_lnmonths  offset(ln months) [exists, equal to the exposure fit]
*     offset_minf the offset ln(expo0): missing in row 1 in Stata (rejected
*                 by the module as non-finite)
*   The model
*     no_pred     no predictors: the defaults, clustered, weighted clustered
*     collinear   x3 = x1 + x2, placed last [exists]
*     few_clust   clusters g3, g5, g6 (1 + mod(cluster_id, k)) [exists]
*     x1_miss     x1 missing in rows 1-25 [exists]
*   Weights (weighted clustered)
*     w_miss, w_zero, w_neg, w_all   missing (rows 26-45), zero (46-65) and
*                 negative (66-85) weights, and all three (behavior); w_kept
*                 the fit on the rows with a positive weight [exists]
*
* Results file: one row per value, with the columns case, model (poisson,
* nbreg, cntml), family (poisson, nb2), se_type (robust, cluster, oim),
* weights (none or the weight variable), tol (default, tight), cluster (the
* cluster variable), block, term, col, quantity, value (double) and strvalue.
* Block msg: the lines a fit printed that are warnings, notes or error
* messages, its counts of "(not concave)" and "(backed up)" iteration lines,
* and last_line when the return code is not 0. Block fit: rc, the e()
* scalars (alpha, chi2_c and, for cntml, max_gradient, std_gradient,
* polish_steps, cnt_stable), exists, chi2type, vce, omitted, rank_V,
* max_abs_b, max_se, seconds; recorded after an error only if e(b) was
* posted (posted_after_error = 1). Block coef: r(table)'s b, se, z, pvalue,
* ll, ul. Block data: each edge variable's count and sum. Block ypois: y_pois
* row by row (term = the row), since R cannot redraw Stata's numbers.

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
local target "`refdir'/stata_countreg_edge_behavior.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/45_stata_count_edge.log", replace text name(ce)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
display "Tight tolerances: `TOL'; reference folder `refdir'"
which poisson
which nbreg
do validation/45a_stata_count_ml.do

capture frame drop F_edge
frame create F_edge str24 case str8 model str8 family str8 se_type str10 weights str8 tol str10 cluster ///
    str6 block str40 term str40 col str24 quantity double value str244 strvalue

* Labels of the current fit
capture program drop setc
program define setc
    args case model family se wt tol cl
    global C_case "`case'"
    global C_model "`model'"
    global C_family "`family'"
    global C_se "`se'"
    global C_wt "`wt'"
    global C_tol "`tol'"
    global C_cl "`cl'"
end

capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_model") ("$C_family") ("$C_se") ("$C_wt") ("$C_tol") ("$C_cl") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* The canonical name of a column of r(table): the outcome's equation dropped
* (lnalpha kept as "lnalpha"), factor levels as <level>.<factor>
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "lnalpha") local nm "lnalpha"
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
            prow `block' "`r(name)'" "" `q' `T'[`i',`j']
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|does not vary|responsible|negative|zero for all|only one of|LR test|r\([0-9]+\);)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            prow msg "" "" line`k' . `"`macval(t)'"'
            display as text `"  message: `macval(t)'"'
        }
    }
    file close `fh'
    prow msg "" "" n_not_concave `nc'
    prow msg "" "" n_backed_up `bu'
    display as text "  iteration lines marked (not concave): `nc'; (backed up): `bu'"
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        prow msg "" "" last_line . `"`macval(last)'"'
    }
end

capture program drop rclear
program define rclear, rclass
    return clear
end

* Run the command line after the classification (exists) under capture
* noisily and record it (script 21's efit, as script 38's)
capture program drop efit
program define efit
    gettoken exists 0 : 0
    display as text _n "==== $C_case ($C_model, $C_family, $C_se, $C_wt, $C_tol): `0'"
    tempfile msgfile
    tempname T B
    ereturn clear
    rclear
    timer clear 1
    timer on 1
    quietly log off ce
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `T' = r(table)
    quietly log close msgs
    quietly log on ce
    timer off 1
    quietly timer list 1
    prow fit "" "" seconds r(t1)
    prow fit "" "" rc `rc'
    prow fit "" "" exists `exists'
    emsgs "`msgfile'.log" `rc'
    erase "`msgfile'.log"
    local posted = 0
    if `rc' != 0 {
        display as text "  return code `rc'"
        capture confirm matrix e(b)
        local nob = _rc
        capture confirm matrix e(V)
        if `nob' | _rc | "`e(cmd)'" == "" exit
        local posted = 1
        prow fit "" "" posted_after_error 1
        display as text "  e(b) was posted: recorded"
    }
    if missing(rownumb(`T', "b")) {
        assert `posted' | "`e(cmd)'" == "cntml"
        quietly ereturn display
        matrix `T' = r(table)
    }
    matrix `B' = e(b)
    post_table coef `T'
    foreach s in N N_clust ll ll_0 ll_c chi2 chi2_c df_m p r2_p rank converged ic rc alpha max_gradient std_gradient polish_steps cnt_stable ml_rc ml_converged {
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
        st_numscalar("E_MAXB", max(abs(st_matrix("e(b)")))); ///
        st_numscalar("E_MAXSE", max(sqrt(diagonal(V_))))
    prow fit "" "" rank_V scalar(E_RANK_V)
    prow fit "" "" max_abs_b scalar(E_MAXB)
    prow fit "" "" max_se scalar(E_MAXSE)
    display as text "  N = " e(N) ", converged = " e(converged) ", iterations = " e(ic) ", rank of e(V) = " ///
        scalar(E_RANK_V) " of " colsof(`B') ", max |b| = " %12.4g scalar(E_MAXB) ", max SE = " %12.4g scalar(E_MAXSE) ///
        "; ll = " %21.0g e(ll) "; omitted:`omitted'"
end

* poisson and nbreg at both tolerances and, when the estimate exists, cntml
* (tight). Arguments: case, exists for Poisson, exists for NB2, the SE type
* ("default": robust for Poisson, model-based for NB2), the weight variable
* ("-" for none), the cluster variable ("-" for none), the exposure or
* offset option ("-" for none), then the varlist and an optional if.
capture program drop fcase
program define fcase
    gettoken case 0 : 0
    gettoken ep 0 : 0
    gettoken enb 0 : 0
    gettoken se 0 : 0
    gettoken wv 0 : 0
    gettoken cl 0 : 0
    gettoken eopt 0 : 0
    if "`wv'" == "-" local wv ""
    if "`cl'" == "-" local cl ""
    if "`eopt'" == "-" local eopt ""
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
    foreach fam in poisson nb2 {
        local cmd = cond("`fam'" == "poisson", "poisson", "nbreg")
        local ex = cond("`fam'" == "poisson", "`ep'", "`enb'")
        local s = "`se'"
        if "`s'" == "default" local s = cond("`fam'" == "poisson", "robust", "oim")
        local vce = cond("`s'" == "cluster", "vce(cluster `cl')", "vce(`s')")
        setc `case' `cmd' `fam' `s' `wlab' default `cl'
        efit `ex' `cmd' `vars' `wexp' `ifin', `eopt' `vce'
        setc `case' `cmd' `fam' `s' `wlab' tight `cl'
        efit `ex' `cmd' `vars' `wexp' `ifin', `eopt' `vce' `TOL'
        if "`ex'" == "1" {
            setc `case' cntml `fam' `s' `wlab' tight `cl'
            efit `ex' cntml `vars' `wexp' `ifin', model(`fam') `eopt' `vce' tolopts(`TOL')
        }
        if "`ex'" == "2" {
            * NB2 at alpha = 0: the module reports the Poisson fit with the NB2
            * analysis's SEs; its Stata reference is poisson (and cntml)
            setc `case' poisson `fam' `s' `wlab' tight `cl'
            efit `ex' poisson `vars' `wexp' `ifin', `eopt' `vce' `TOL'
            setc `case' cntml `fam' `s' `wlab' tight `cl'
            efit `ex' cntml `vars' `wexp' `ifin', model(poisson) `eopt' `vce' tolopts(`TOL')
        }
    }
end

* -------------------------------------------------------------------- data
use "validation/data/sim_count.dta", clear
rename late_payments y
generate long row = _n
generate byte Z = y == 0
generate byte P = y > 0
bysort Z (row): generate long rk = _n
sort row
tabulate Z
generate byte fz = cond(Z & rk <= 40, 4, f1)
generate byte ft = cond(Z & rk <= 40, 4, cond(Z & rk > 40 & rk <= 80, 5, f1))
generate byte f0 = cond(Z & rk <= 40, 0, f1)
generate byte fr = cond((Z & rk <= 40) | (P & rk == 1), 4, f1)
generate double xp = cond(Z, exp(x2), 0)
generate double xz = cond(Z, 0, exp(x1))
generate double xt = cond(Z, x2, 0)
generate double xa = x1 + cond(Z, exp(x2), 0)
generate double xb = x1
generate double xa1 = xa + cond(P & rk == 1, 0.5, 0)
generate long y_neg = cond(row == 1, -1, y)
generate byte y_zero = 0
generate double y_half = y / 2
generate byte y_bin = y > 0
generate byte y_012 = min(y, 2)
generate double y_big = y + 1e9
generate double y_huge = y * 1e6
* y_det: the design mean of script 44, a = ln(2 / (21 mean(exp(x'slopes))))
generate double es = exp(0.5 * x1 - 0.4 * x2 + 0.3 * (f1 == 2) + 0.6 * (f1 == 3))
quietly summarize es
local a = ln(2 / (21 * r(mean)))
display "design intercept " %20.15f `a'
generate double mu_d = months_observed * exp(`a') * es
generate long y_det = floor(mu_d + 0.5)
set seed 41261028
generate long y_pois = rpoisson(mu_d)
assert !missing(y_pois)
generate double expo0 = cond(row == 1, 0, months_observed)
generate double exponeg = cond(row == 1, -1, months_observed)
generate double expo_miss = cond(row <= 25, ., months_observed)
generate double lnmonths = ln(months_observed)
generate double lnexpo0 = ln(expo0)
generate double x1_miss = cond(row <= 25, ., x1)
generate double x3 = x1 + x2
generate byte g3 = 1 + mod(cluster_id, 3)
generate byte g5 = 1 + mod(cluster_id, 5)
generate byte g6 = 1 + mod(cluster_id, 6)
generate double w_miss = cond(inrange(row, 26, 45), ., w)
generate double w_zero = cond(inrange(row, 46, 65), 0, w)
generate double w_neg = cond(inrange(row, 66, 85), -w, w)
generate double w_all = cond(inrange(row, 26, 45), ., cond(inrange(row, 46, 65), 0, cond(inrange(row, 66, 85), -w, w)))
setc data none none none none none ""
foreach v in y fz ft f0 fr xp xz xt xa xb xa1 y_neg y_half y_bin y_012 y_big y_huge mu_d y_det y_pois ///
    expo0 exponeg expo_miss lnmonths x1_miss x3 g3 g5 g6 w_miss w_zero w_neg w_all {
    quietly summarize `v'
    prow data "`v'" "" n r(N)
    prow data "`v'" "" sum r(sum)
}
foreach v in fz ft f0 fr {
    tabulate `v' Z
}
* y_pois row by row (block ypois), for the R references of script 45b
forvalues i = 1/`=_N' {
    prow ypois "`i'" "" y_pois y_pois[`i']
}

* ------------------------------------------------------------------ fits
local E "exposure(months_observed)"
* Existence and its negative controls
fcase f_zero 0 0 default - - `E' y x1 x2 i.fz
fcase f_zero_kept 1 1 default - - `E' y x1 x2 i.fz if fz != 4
fcase f_two 0 0 default - - `E' y x1 x2 i.ft
fcase f_two_kept 1 1 default - - `E' y x1 x2 i.ft if ft < 4
fcase f_ref 0 0 default - - `E' y x1 x2 i.f0
fcase f_ref_kept 1 1 default - - `E' y x1 x2 i.f0 if f0 != 0
fcase f_rare 1 1 default - - `E' y x1 x2 i.fr
fcase x_zint 0 0 default - - `E' y xp x1 x2 i.f1
fcase x_zpos 1 1 default - - `E' y xz x1 x2 i.f1
fcase x_two 1 1 default - - `E' y xt x1 x2 i.f1
fcase comb 0 0 default - - `E' y xa xb x2 i.f1
fcase comb1 1 1 default - - `E' y xa1 xb x2 i.f1
* The outcome
fcase y_neg . . default - - `E' y_neg x1 x2 i.f1
fcase y_zero . . default - - `E' y_zero x1 x2 i.f1
fcase y_half 1 . default - - `E' y_half x1 x2 i.f1
fcase y_bin 1 2 default - - `E' y_bin x1 x2 i.f1
fcase y_012 1 2 default - - `E' y_012 x1 x2 i.f1
fcase y_big 1 1 default - - `E' y_big x1 x2 i.f1
fcase y_huge 1 1 default - - `E' y_huge x1 x2 i.f1
fcase y_det 1 2 default - - `E' y_det x1 x2 i.f1
fcase y_pois 1 1 default - - `E' y_pois x1 x2 i.f1
* Exposure and offset
fcase expo0 . . default - - exposure(expo0) y x1 x2 i.f1
fcase exponeg . . default - - exposure(exponeg) y x1 x2 i.f1
fcase expo_miss 1 1 default - - exposure(expo_miss) y x1 x2 i.f1
foreach fam in poisson nbreg {
    local fl = cond("`fam'" == "poisson", "poisson", "nb2")
    setc both `fam' `fl' default none default ""
    efit . `fam' y x1 x2 i.f1, exposure(months_observed) offset(lnmonths)
    setc offset_minf `fam' `fl' default none default ""
    efit . `fam' y x1 x2 i.f1, offset(lnexpo0)
}
fcase offset_lnmonths 1 1 default - - offset(lnmonths) y x1 x2 i.f1
* The model
fcase no_pred 1 1 default - - `E' y
fcase no_pred 1 1 cluster - cluster_id `E' y
fcase no_pred 1 1 cluster w cluster_id `E' y
fcase collinear 1 1 default - - `E' y x1 x2 i.f1 x3
foreach g in g3 g5 g6 {
    fcase few_clust 1 1 cluster - `g' `E' y x1 x2 i.f1
}
fcase x1_miss 1 1 default - - `E' y x1_miss x2 i.f1
* Weights, weighted clustered: the commands' behavior, and the module's fit
foreach v in w_miss w_zero w_neg w_all {
    foreach fam in poisson nbreg {
        local fl = cond("`fam'" == "poisson", "poisson", "nb2")
        setc `v' `fam' `fl' cluster `v' default cluster_id
        efit . `fam' y x1 x2 i.f1 [pweight = `v'], exposure(months_observed) vce(cluster cluster_id)
    }
}
fcase w_kept 1 1 cluster w cluster_id `E' y x1 x2 i.f1 if w_all > 0 & !missing(w_all)

* nc1 and nc2: row 1 repeated last with y = 0 and x1 = -2000 (+2000)
preserve
expand 2 if row == 1, generate(dup)
replace y = 0 if dup
replace x1 = -2000 if dup
fcase nc1 1 1 default - - `E' y x1 x2 i.f1
replace x1 = 2000 if dup
fcase nc2 1 1 default - - `E' y x1 x2 i.f1
restore

frame F_edge {
    compress
    save "`target'"
}
display as text "wrote `target'"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ce
