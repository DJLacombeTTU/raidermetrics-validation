* 63_stata_interval_edge.do
*
* The edge cases of the interval regression analysis (TOBIT_SPEC.md,
* Section 4, "Interval regression: scripts 62 to 67", "The edge cases"):
* for every case of validation/data/sim_interval_edge.dta (script 62), what
* Stata's -intreg- does, at the tight tolerances and at its defaults
* (behavior), and, wherever the case's estimate exists, the fit by the ml
* evaluator limml (57a_stata_tobit_ml.do, unchanged), the judged Stata
* reference. Each case's code is the one its construction implies (column
* code below); script 63b's R classification must agree with every one.
* It runs once: its file is a reference file, written without replace
* (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\63_stata_interval_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. limml is defined by validation/57a_stata_tobit_ml.do.
*
* Reads   validation/data/sim_interval_edge.dta (script 62), or the copy in
*         the folder named by RAIDERMETRICS_REF_DIR when it is set
* Writes  validation/output/63_stata_interval_edge.log
*         <refdir>/stata_limreg_interval_edge.dta; <refdir> the folder named
*         by RAIDERMETRICS_REF_DIR when it is set, otherwise
*         validation/reference; the log goes to the same folder when
*         RAIDERMETRICS_REF_DIR is set
*
* The cases (the bounds lo and hi; the predictors; the SEs):
*   case          predictors     SEs                    exists  code
*   ed_missing    x1 x2 i.f1     model-based            1       exists (5 rows with both bounds missing left out)
*   ed_order      x1 x2 i.f1     model-based            0       bounds_order
*   ed_exact      x1 x2 i.f1     model-based            1       exists (every row exact)
*   ed_collin     x1 x2 x3 i.f1  model-based            1       exists (x3 = 2 x1 - x2 omitted)
*   ed_xmiss      x1 x2 i.f1     model-based            1       exists (25 rows with x1 missing left out)
*   ed_wmiss      x1 x2 i.f1     robust, [pw = w]       1       exists (5 rows with w missing left out)
*   ed_wzero      x1 x2 i.f1     robust, [pw = w]       1       exists (5 rows with w = 0 left out)
*   ed_wneg       x1 x2 i.f1     robust, [pw = w]       1       exists (the row with w < 0 left out)
*   ed_fewcl      x1 x2 i.f1     clustered (3 clusters) 1       exists
*   ed_nopred     (none)         model-based            1       exists
*   ex_sig0       x1             model-based            0       interval_fit
*   ex_const      x1 x2          model-based            0       scale_not_identified
*   ex_gap        x1 x2          model-based            0       scale_not_identified
*   ex_cs         x1 x2          model-based            1       exists
*   ex_cs2        x1 x2          model-based            1       exists
*   ex_lev        x1 x2 i.f1     model-based            1       level_open (f1 = 4 and its rows left out, then a fit)
*   ex_lev_up     x1 x2 i.f1     model-based            1       level_open (the same)
*   ex_split      x1 x2 xc       model-based            0       separation_split
*   ex_comb       x2 xa xb       model-based            0       separation_combination
*   ex_pf         x1 x2          model-based            0       perfect_fit
*   ex_pf_neg     x1 x2          model-based            1       exists
*   ex_wflip      x1 x2          robust, [pw = w]       0       scale_not_identified
*   ex_wflip_unw  x1 x2          model-based            1       exists
*   ex_near       x1 x2          model-based            1       exists, near sigma -> infinity (not judged: its
*                                                               maximum may be beyond the convergence rule)
* intreg runs on every row of the case (rows with both bounds missing are
* left out by intreg itself); limml on the rows the module uses: both bounds
* not both missing, the predictors and weights present, w > 0, and f1 != 4
* for ex_lev and ex_lev_up. limml starts from intreg's estimates on that
* sample (intreg's lnsigma:_cons is limml's ln sigma).
*
* Long form (frame F): case, tool (intreg, limml), tol (tight, default),
* block (spec, fit, coef, msg), quantity, term, value (double), strvalue.
*   spec  exists (1/0), code, judged (1/0), predictors, se_type, weights
*   fit   rc, N, N_unc, N_lc, N_rc, N_int, N_clust, ll, converged, ic,
*         max_abs_b, rank_V, n_bad_var; limml: std_gradient, polish_steps,
*         ml_rc, omitted (strvalue)
*   coef  b, se, z, pvalue per term (limml, and intreg when posted)
*   msg   intreg's messages (lines matching notes, warnings and errors)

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
capture confirm file "`refdir'/stata_limreg_interval_edge.dta"
if _rc == 0 {
    display as error "`refdir'/stata_limreg_interval_edge.dta exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/63_stata_interval_edge.log", replace text name(ie)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; data folder `datadir'; reference folder `refdir'"
which intreg
do validation/57a_stata_tobit_ml.do

capture frame drop F
frame create F str16 case str8 tool str8 tol str8 block str24 quantity str40 term double value str244 strvalue

capture program drop rp
program define rp
    args case tool tol block quantity term value strvalue
    frame post F ("`case'") ("`tool'") ("`tol'") ("`block'") ("`quantity'") ("`term'") (`value') (`"`strvalue'"')
end

* r(table)'s b, se, z, pvalue for every term (names without the equation;
* lnsigma:_cons as lnsigma)
capture program drop post_coef
program define post_coef
    args case tool tol T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue {
        local i = rownumb(`T', "`q'")
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            local nm "`tj'"
            * limml's scale is the free parameter /lnsigma; intreg's lnsigma:_cons
            if ustrregexm("`nm'", "lnsigma") local nm "lnsigma"
            else if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
            rp `case' `tool' `tol' coef `q' "`nm'" `T'[`i',`j']
        }
    }
end

* The fit's diagnostics: the largest |b|, missing variances, the rank of V
mata:
void ie_info(string scalar bn, string scalar vn)
{
    real matrix b, V
    real colvector d
    b = st_matrix(bn)
    V = st_matrix(vn)
    d = diagonal(V)
    st_numscalar("IE_MAXB", max(abs(b)))
    st_numscalar("IE_NBAD", sum(d :>= .))
    st_numscalar("IE_RANK", hasmissing(V) ? -1 : rank(V))
}
end

* intreg under capture noisily, its output in a temporary log scanned for
* messages; then its return code and, when e(b) was posted, the fit
capture program drop run_intreg
program define run_intreg
    gettoken case 0 : 0
    gettoken tol 0 : 0
    display as text _n "==== `case' intreg (`tol'): `0'"
    tempfile mf
    ereturn clear
    quietly log off ie
    quietly log using "`mf'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    tempname T
    capture matrix `T' = r(table)
    local hasT = !_rc
    quietly log close msgs
    quietly log on ie
    rp `case' intreg `tol' fit rc "" `rc'
    display as text "  return code `rc'"
    local k = 0
    tempname fh
    file open `fh' using "`mf'.log", read text
    file read `fh' line
    local eof = r(eof)
    while `eof' == 0 {
        local t = strtrim(subinstr(`"`macval(line)'"', `"""', "'", .))
        if ustrregexm(`"`macval(t)'"', "(Warning|warning|[Nn]ote:|convergence not achieved|not allowed|omitted|collinear|invalid|must be|negative|r\([0-9]+\);|initial values|not concave|backed up)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            if `k' <= 30 rp `case' intreg `tol' msg line`k' "" . `"`macval(t)'"'
        }
        * r(eof) is read before rp runs again: frame post clears r()
        file read `fh' line
        local eof = r(eof)
    }
    file close `fh'
    erase "`mf'.log"
    capture confirm matrix e(b)
    if _rc exit
    if "`e(cmd)'" != "intreg" exit
    foreach s in N N_unc N_lc N_rc N_int N_clust ll converged ic {
        capture rp `case' intreg `tol' fit `s' "" e(`s')
    }
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    mata: ie_info("`b'", "`V'")
    rp `case' intreg `tol' fit max_abs_b "" scalar(IE_MAXB)
    rp `case' intreg `tol' fit n_bad_var "" scalar(IE_NBAD)
    rp `case' intreg `tol' fit rank_V "" scalar(IE_RANK)
    if `hasT' post_coef `case' intreg `tol' `T'
    display as text "  N " e(N) ", ll " %21.0g e(ll) ", converged " e(converged) ", max|b| " %12.0g scalar(IE_MAXB) ", rank(V) " scalar(IE_RANK)
end

* ------------------------------------------------------------------ the cases
use "`datadir'/sim_interval_edge.dta", clear
generate double y = cond(missing(lo), hi, lo)
generate double ta = .
generate double tb = .
tempfile edge
save `edge'

local cases ed_missing ed_order ed_exact ed_collin ed_xmiss ed_wmiss ed_wzero ed_wneg ed_fewcl ed_nopred ///
    ex_sig0 ex_const ex_gap ex_cs ex_cs2 ex_lev ex_lev_up ex_split ex_comb ex_pf ex_pf_neg ex_wflip ex_wflip_unw ex_near
foreach c of local cases {
    use `edge', clear
    keep if case == "`c'"
    assert _N > 0
    * the specification
    local rhs "x1 x2 i.f1"
    if "`c'" == "ed_collin" local rhs "x1 x2 x3 i.f1"
    if "`c'" == "ed_nopred" local rhs ""
    if "`c'" == "ex_sig0" local rhs "x1"
    if inlist("`c'", "ex_const", "ex_gap", "ex_cs", "ex_cs2", "ex_pf", "ex_pf_neg", "ex_wflip", "ex_wflip_unw", "ex_near") local rhs "x1 x2"
    if "`c'" == "ex_split" local rhs "x1 x2 xc"
    if "`c'" == "ex_comb" local rhs "x2 xa xb"
    local vce "vce(oim)"
    local wexp ""
    if inlist("`c'", "ed_wmiss", "ed_wzero", "ed_wneg", "ex_wflip") {
        local vce "vce(robust)"
        local wexp "[pweight = w]"
    }
    if "`c'" == "ed_fewcl" local vce "vce(cluster cluster_id)"
    local exists = !inlist("`c'", "ed_order", "ex_sig0", "ex_const", "ex_gap", "ex_split", "ex_comb", "ex_pf", "ex_wflip")
    local code "exists"
    if "`c'" == "ed_order" local code "bounds_order"
    if "`c'" == "ex_sig0" local code "interval_fit"
    if inlist("`c'", "ex_const", "ex_gap", "ex_wflip") local code "scale_not_identified"
    if inlist("`c'", "ex_lev", "ex_lev_up") local code "level_open"
    if "`c'" == "ex_split" local code "separation_split"
    if "`c'" == "ex_comb" local code "separation_combination"
    if "`c'" == "ex_pf" local code "perfect_fit"
    local judged = `exists' & "`c'" != "ex_near"
    rp `c' spec "" spec exists "" `exists'
    rp `c' spec "" spec code "" . "`code'"
    rp `c' spec "" spec judged "" `judged'
    rp `c' spec "" spec predictors "" . "`rhs'"
    rp `c' spec "" spec se_type "" . "`vce'"
    rp `c' spec "" spec weights "" . "`wexp'"
    * intreg on the case's rows, as a user would run it
    run_intreg `c' tight intreg lo hi `rhs' `wexp', `vce' `TOL'
    run_intreg `c' default intreg lo hi `rhs' `wexp', `vce'
    if !`exists' continue
    * limml on the rows the module uses
    generate byte use_ = !(missing(lo) & missing(hi))
    foreach v in x1 x2 x3 xa xb xc f1 w cluster_id {
        quietly replace use_ = 0 if missing(`v')
    }
    if "`wexp'" != "" quietly replace use_ = 0 if w <= 0
    if inlist("`c'", "ex_lev", "ex_lev_up") quietly replace use_ = 0 if f1 == 4
    quietly count if use_
    display as text "  limml sample: " r(N) " rows"
    capture noisily intreg lo hi `rhs' `wexp' if use_, `vce' `TOL'
    local irc = _rc
    tempname B0
    * ed_collin starts from limml's own start: intreg's e(b) holds the
    * omitted x3, which need not line up with ml's columns
    if (`irc' == 0 | `irc' == 430) & "`c'" != "ed_collin" {
        matrix `B0' = e(b)
        capture noisily limml y `rhs' `wexp' if use_, lo(lo) hi(hi) ta(ta) tb(tb) `vce' tolopts(`TOL') from(`B0')
    }
    else capture noisily limml y `rhs' `wexp' if use_, lo(lo) hi(hi) ta(ta) tb(tb) `vce' tolopts(`TOL')
    local lrc = _rc
    rp `c' limml tight fit rc "" `lrc'
    if `lrc' {
        if `judged' {
            display as error "limml failed on `c', a judged case"
            exit `lrc'
        }
        continue
    }
    foreach s in N N_clust ll converged std_gradient polish_steps ml_rc ml_converged ic {
        capture rp `c' limml tight fit `s' "" e(`s')
    }
    local om ""
    local bn : colfullnames e(b)
    foreach t of local bn {
        if strpos("`t'", "o.") & !strpos("`t'", "b.") {
            local t2 = ustrregexra("`t'", "^[^:]*:", "")
            local om "`om' `t2'"
        }
    }
    rp `c' limml tight fit omitted "" . "`=strtrim("`om'")'"
    tempname T
    quietly ereturn display
    matrix `T' = r(table)
    post_coef `c' limml tight `T'
    display as text "  limml: converged " e(converged) ", std gradient " %9.3e e(std_gradient) ", ll " %21.0g e(ll) ", N " e(N)
    if `judged' assert e(converged) == 1
}

frame F {
    compress
    save "`refdir'/stata_limreg_interval_edge.dta"
    display as text "wrote `refdir'/stata_limreg_interval_edge.dta: " _N " rows"
}
display as text _n "Done: " c(current_date) " " c(current_time)
log close ie
