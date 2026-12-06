* 50_stata_zi_edge.do
*
* Stata's zip and zinb in the zero-inflated models' existence and edge cases
* (COUNT_SPEC.md, Section 9, Z0 d and e; Z1, "The validation pipeline", the
* edge cases), and, for every case whose estimate exists, the fit by the ml
* evaluator ziml of 50a_stata_zi_ml.do. It runs once: its results file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1). Run in batch mode from the repository root
* (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\50_stata_zi_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. ziml is defined by validation/50a_stata_zi_ml.do.
*
* Reads   validation/data/sim_count.dta
* Writes  validation/output/50_stata_zi_edge.log
*         <refdir>/stata_zi_edge_behavior.dta, <refdir> the folder named by the
*         environment variable RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log goes to the same folder when
*         RAIDERMETRICS_REF_DIR is set
*
* The drawn outcomes are Z0's (validation/exploration/z0_stata_zi.do), rebuilt
* with its seed (47261027) and draw order and asserted: y_pois (593 zeros),
* y_zip (876) and y_few (110); block draws records them row by row, since R
* cannot redraw Stata's numbers. Every other edge variable is a deterministic
* function of the data's columns and row order; block data records each one's
* count and sum.
*
* Fits: zip and zinb at their default tolerances (tol "default") and at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) (tol "tight"); ziml
* at the tight tolerances for the cases whose estimate exists. Every fit with
* exposure(months_observed); the count equation x1 x2 i.f1 and the inflation
* equation x2 i.f1 unless marked; standard errors the analyses' defaults (ZIP
* robust, ZINB model-based) unless marked.
*
* exists (COUNT_SPEC.md, Z1, "The checks"): 1 the estimate exists; 0 it does
* not (separation, in either equation); 2 ZINB's maximum lies at alpha = 0,
* so the module reports the ZIP fit with the ZINB analysis's SEs (zip and
* ziml(zip) run with family zinb); 3 the boundary pi -> 0 for every row (the
* likelihood rises toward the fit without inflation; the module reports the
* fit without inflation, with the INFO Notice inflation_boundary: changed
* after Z3, when the module's rejection was reversed, COUNT_SPEC.md Section 9,
* "Changes after Z3", change 1; this file's codes and values are unchanged);
* 5 no maximum without separation: inflation coefficients diverge so that
* pi -> 0 for some rows only, the supremum above the fit without inflation
* (found in Z2 Stage A; rejected by the module with inflation_not_identified,
* after the fit by C2b/C2c or by the ridge and separation searches added
* after Z3); . a case the module rejects for other reasons; - not run for
* that model.
*
* Cases (late_payments_zi, y, unless marked)
*   Inflation-equation separation
*     dpos_inf      dpos (1 in the rows with row % 10 == 0 and y > 0) in the
*                   inflation equation [0]
*     dzero_inf     dzero (the same rows with y == 0) in the inflation equation [0]
*     dzero_both    dzero in both equations [0; the count equation's rule first]
*     xzint_inf     x_zint (exp(x2) on the zeros, 0 elsewhere) [0]
*     xzpos_inf     x_zpos (0 on the zeros, exp(x1) elsewhere) [0]
*     f4_inf        f4: f1 with level 4 on the dzero rows (all 0) [0];
*     f4_inf_kept   the fit without them, the module's result [1]
*     f4p_inf       f4p: level 4 on the dpos rows (all positive) [0]
*   Negative controls
*     dpos_cnt      dpos in the count equation: ZIP [1]; ZINB [5: pi -> 0 for
*                   the High-income rows]
*     xzpos_cnt     x_zpos in the count equation: ZIP [1]; ZINB [3]
*     ypois_icons   y_pois, inflate(_cons): ZIP [1]
*     lp_icons      late_payments, inflate(_cons): ZINB [1]
*     lp_inf        late_payments: ZIP [1]; ZINB [5]
*     yzip_inf      y_zip: ZIP [1]; ZINB [2]
*   The boundary pi -> 0
*     ypois_inf     y_pois: ZIP [5]
*     yfew_inf      y_few: ZIP [3], ZINB [3]
*   Outcomes
*     nozero        y + 1 [.]; allzero 0 [.]; y_half y/2 [.]; y_neg row 1 at -1 [.]
*   The rest
*     x2miss_inf    the inflation equation's x2 missing in rows 1-25 [1]
*     fsingle_inf   an inflation factor with one level present [1]
*     xconst_inf    an inflation covariate equal to 5 (collinear with the
*                   inflation constant) [1]
*     few_clust     clustered by g3, g5, g6 (1 + mod(cluster_id, k)) [1]
*     w10           probability weights 10 w, robust [1]
*     both          exposure() and offset() together [.]
*
* Results file: one row per value, with the columns case, model (zip, zinb,
* ziml), family (zip, zinb), se_type, weights, tol, cluster, block, term, col,
* quantity, value and strvalue, as script 45's.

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
local target "`refdir'/stata_zi_edge_behavior.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/50_stata_zi_edge.log", replace text name(ze)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time) "; maxiter " c(maxiter)
display "Tight tolerances: `TOL'; reference folder `refdir'"
which zip
which zinb
do validation/50a_stata_zi_ml.do

capture frame drop F_edge
frame create F_edge str24 case str8 model str8 family str8 se_type str10 weights str8 tol str10 cluster ///
    str6 block str40 term str40 col str24 quantity double value str244 strvalue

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

* The canonical name of a column of r(table): lnalpha as "lnalpha"; the
* inflation equation's as inflate:<term>; the count equation's without its
* equation; factor levels as <level>.<factor>
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    local pre ""
    if ustrregexm("`nm'", "lnalpha") local nm "lnalpha"
    else if ustrregexm("`nm'", "^inflate:(.*)$") {
        local pre "inflate:"
        local nm = ustrregexs(1)
    }
    else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
    if ustrregexm("`nm'", "^([0-9]+)[a-z]*\.(.+)$") local nm = ustrregexs(1) + "." + ustrregexs(2)
    return local name "`pre'`nm'"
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|does not vary|never varies|never equal|responsible|negative|only one of|cannot specify|r\([0-9]+\);)") {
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

* Run the command line after the classification (exists) under capture
* noisily and record it (script 45's efit)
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
    quietly log off ze
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `T' = r(table)
    quietly log close msgs
    quietly log on ze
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
        assert `posted' | "`e(cmd)'" == "ziml"
        quietly ereturn display
        matrix `T' = r(table)
    }
    matrix `B' = e(b)
    post_table coef `T'
    foreach s in N N_clust N_zero ll ll_0 chi2 chi2_cp df_m p rank converged ic rc max_gradient std_gradient polish_steps ml_rc ml_converged {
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

* zip and zinb at both tolerances and, when the estimate exists, ziml (tight).
* Arguments: case, exists for ZIP, exists for ZINB ("-" not run), the SE type
* ("default": robust for ZIP, model-based for ZINB), the weight variable ("-"
* for none), the cluster variable ("-" for none), the inflation equation (a
* varlist or _cons, quoted), then the outcome and the count equation and an
* optional if.
capture program drop zcase
program define zcase
    gettoken case 0 : 0
    gettoken ezip 0 : 0
    gettoken ezinb 0 : 0
    gettoken se 0 : 0
    gettoken wv 0 : 0
    gettoken cl 0 : 0
    gettoken infl 0 : 0
    if "`wv'" == "-" local wv ""
    if "`cl'" == "-" local cl ""
    local wexp ""
    if "`wv'" != "" local wexp "[pweight = `wv']"
    local wlab = cond("`wv'" == "", "none", "`wv'")
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    local E "exposure(months_observed)"
    local vars = strtrim("`0'")
    local ifin ""
    if ustrregexm("`vars'", "^(.*) (if .*)$") {
        local ifin = ustrregexs(2)
        local vars = ustrregexs(1)
    }
    foreach fam in zip zinb {
        local ex = cond("`fam'" == "zip", "`ezip'", "`ezinb'")
        if "`ex'" == "-" continue
        local s = "`se'"
        if "`s'" == "default" local s = cond("`fam'" == "zip", "robust", "oim")
        local vce = cond("`s'" == "cluster", "vce(cluster `cl')", "vce(`s')")
        setc `case' `fam' `fam' `s' `wlab' default `cl'
        efit `ex' `fam' `vars' `wexp' `ifin', inflate(`infl') `E' `vce'
        setc `case' `fam' `fam' `s' `wlab' tight `cl'
        efit `ex' `fam' `vars' `wexp' `ifin', inflate(`infl') `E' `vce' `TOL'
        if "`ex'" == "1" {
            tempname BC
            matrix `BC' = e(b)
            setc `case' ziml `fam' `s' `wlab' tight `cl'
            efit `ex' ziml `vars' `wexp' `ifin', model(`fam') link(logit) inflate(`infl') `E' `vce' tolopts(`TOL') from(`BC')
        }
        if "`ex'" == "2" {
            * ZINB at alpha = 0: the module reports the ZIP fit with the ZINB
            * analysis's SEs; its Stata reference is zip (and ziml's ZIP)
            setc `case' zip `fam' `s' `wlab' tight `cl'
            efit `ex' zip `vars' `wexp' `ifin', inflate(`infl') `E' `vce' `TOL'
            tempname BC
            matrix `BC' = e(b)
            setc `case' ziml `fam' `s' `wlab' tight `cl'
            efit `ex' ziml `vars' `wexp' `ifin', model(zip) link(logit) inflate(`infl') `E' `vce' tolopts(`TOL') from(`BC')
        }
    }
end

* -------------------------------------------------------------------- data
use "validation/data/sim_count.dta", clear
assert _N == 2000
* Z0's draws (validation/exploration/z0_stata_zi.do), rebuilt in its order
generate long row = _n
generate double lnmonths = ln(months_observed)
generate byte middle = f1 == 2
generate byte high = f1 == 3
generate double oz = 0.3 * x1
set seed 47261027
generate double mu = months_observed * exp(-2.934827518208 + 0.5 * x1 - 0.4 * x2 + 0.3 * middle + 0.6 * high)
generate double pi_true = invlogit(-1.2 + 0.6 * x2 - 0.5 * high)
generate long y_pois = rpoisson(mu)
generate double u_zip = runiform()
generate long y_zip = cond(u_zip < pi_true, 0, rpoisson(mu))
generate double u_few = runiform()
generate long y_few = late_payments_zi + (late_payments_zi == 0 & u_few < 0.9)
foreach v in y_pois y_zip y_few {
    quietly count if `v' == 0
    local z_`v' = r(N)
}
display "zeros: y_pois `z_y_pois', y_zip `z_y_zip', y_few `z_y_few'"
assert `z_y_pois' == 593 & `z_y_zip' == 876 & `z_y_few' == 110
* the edge variables
generate long y = late_payments_zi
generate byte dpos = mod(row, 10) == 0 & y > 0
generate byte dzero = mod(row, 10) == 0 & y == 0
generate double x_zint = cond(y == 0, exp(x2), 0)
generate double x_zpos = cond(y == 0, 0, exp(x1))
generate byte f4 = cond(dzero, 4, f1)
generate byte f4p = cond(dpos, 4, f1)
generate long y_nozero = y + 1
generate byte y_allzero = 0
generate double y_half = y / 2
generate long y_neg = cond(row == 1, -1, y)
generate double x2_miss = cond(row <= 25, ., x2)
generate byte fsingle = 1
generate byte xconst = 5
generate byte g3 = 1 + mod(cluster_id, 3)
generate byte g5 = 1 + mod(cluster_id, 5)
generate byte g6 = 1 + mod(cluster_id, 6)
generate double w10 = 10 * w
setc data none none none none none ""
foreach v in y late_payments y_pois y_zip y_few dpos dzero x_zint x_zpos f4 f4p y_nozero y_half y_neg x2_miss g3 g5 g6 w10 {
    quietly summarize `v'
    prow data "`v'" "" n r(N)
    prow data "`v'" "" sum r(sum)
}
tabulate f4 dzero
tabulate f4p dpos
setc draws none none none none none ""
forvalues i = 1/`=_N' {
    prow draws "`i'" "" y_pois y_pois[`i']
    prow draws "`i'" "" y_zip y_zip[`i']
    prow draws "`i'" "" y_few y_few[`i']
}

* ------------------------------------------------------------------ fits
local CNT "x1 x2 i.f1"
local INF "x2 i.f1"
* Inflation-equation separation
zcase dpos_inf 0 0 default - - "`INF' dpos" y `CNT'
zcase dzero_inf 0 0 default - - "`INF' dzero" y `CNT'
zcase dzero_both 0 0 default - - "`INF' dzero" y `CNT' dzero
zcase xzint_inf 0 0 default - - "`INF' x_zint" y `CNT'
zcase xzpos_inf 0 0 default - - "`INF' x_zpos" y `CNT'
zcase f4_inf 0 0 default - - "x2 i.f4" y `CNT'
zcase f4_inf_kept 1 1 default - - "x2 i.f4" y `CNT' if f4 != 4
zcase f4p_inf 0 0 default - - "x2 i.f4p" y `CNT'
* Negative controls
zcase dpos_cnt 1 5 default - - "`INF'" y `CNT' dpos
zcase xzpos_cnt 1 3 default - - "`INF'" y `CNT' x_zpos
zcase ypois_icons 1 - default - - "_cons" y_pois `CNT'
zcase lp_icons - 1 default - - "_cons" late_payments `CNT'
zcase lp_inf 1 5 default - - "`INF'" late_payments `CNT'
zcase yzip_inf 1 2 default - - "`INF'" y_zip `CNT'
* The boundary pi -> 0
zcase ypois_inf 5 - default - - "`INF'" y_pois `CNT'
zcase yfew_inf 3 3 default - - "`INF'" y_few `CNT'
* Outcomes
zcase nozero . . default - - "`INF'" y_nozero `CNT'
zcase allzero . . default - - "`INF'" y_allzero `CNT'
zcase y_half . . default - - "`INF'" y_half `CNT'
zcase y_neg . . default - - "`INF'" y_neg `CNT'
* The rest
zcase x2miss_inf 1 1 default - - "x2_miss i.f1" y `CNT'
zcase fsingle_inf 1 1 default - - "x2 i.fsingle" y `CNT'
zcase xconst_inf 1 1 default - - "`INF' xconst" y `CNT'
foreach g in g3 g5 g6 {
    zcase few_clust 1 1 cluster - `g' "`INF'" y `CNT'
}
zcase w10 1 1 robust w10 - "`INF'" y `CNT'
foreach fam in zip zinb {
    setc both `fam' `fam' default none default ""
    efit . `fam' y `CNT', inflate(`INF') exposure(months_observed) offset(lnmonths)
}

frame F_edge {
    compress
    save "`target'"
}
display as text "wrote `target'"
display as text _n "Done: " c(current_date) " " c(current_time)
log close ze
