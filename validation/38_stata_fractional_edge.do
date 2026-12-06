* 38_stata_fractional_edge.do
*
* Stata's fracreg logit and fracreg probit in the fractional regression
* analysis's edge cases (FRACTIONAL_SPEC.md, Section 4, "Edge cases";
* Section 5, test 4), and, for every case whose estimate exists by the theory
* (Section 1, "Perfect prediction and nonexistence"), the fit by the ml
* evaluator fracml of 38a_stata_fractional_ml.do (FD3). It runs once: its
* results file is a reference file, written without replace, and never
* modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\38_stata_fractional_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons: none. fracml is defined by validation/38a_stata_fractional_ml.do.
*
* Reads   validation/data/sim_fractional.dta (written by script 37)
* Writes  validation/output/38_stata_fractional_edge.log
*         <refdir>/stata_fracreg_edge_behavior.dta, <refdir> the folder named
*         by the environment variable RAIDERMETRICS_REF_DIR when it is set,
*         otherwise validation/reference; the log goes to the same folder
*         when RAIDERMETRICS_REF_DIR is set
*
* Every edge variable is a deterministic function of the data's columns and
* row order (no random numbers), so the R tests rebuild it; block data
* records each one's row count and sum.
*
* Fits. fracreg: at its default tolerances with its default iterate(16000)
* (tol "default": Stata's behavior as a user meets it), and at
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) with iterate(1000)
* (tol "tight"). fracml: at the tight tolerances (tol "tight"), for the cases
* whose estimate exists (fit exists = 1). Each fit's iteration log goes only
* to a temporary log, read for its messages and counts. Robust SEs unless
* marked.
*
* Cases (Z, I, O: the rows at 0, interior, at 1; the constructions of script
* 36, part h, on stock_share)
*   Separation (the theory's classification in brackets)
*     x_zero_at0    xz = 0 where y = 0, exp(x1) elsewhere; rows with y < 1 [exists]
*     x_zero_int    xp = exp(x2) on the rows at 0, 0 elsewhere [infinite]
*     x_split       xs = 0 on I, -exp(x1) on Z, exp(x2) on O [infinite]
*     x_split1      xs with the first interior row at 0.5 [exists]
*     x_split_noint xs on the rows at 0 or 1 only [infinite]; also logit and
*                   probit on the same rows
*     f_zero        level 4 = the first 40 rows at 0 [infinite]; f_zero_kept:
*                   the fit without them (the module's result) [exists]
*     f_one         level 4 = the first 30 rows at 1 [infinite]; f_one_kept [exists]
*     f_mixed01     level 4 = the first 20 rows at 0 and the first 20 at 1 [exists]
*     f_both        level 4 = 20 rows at 0, level 5 = 20 rows at 1 [infinite];
*                   f_both_kept [exists]
*     f_rare        level 4 = the first 40 rows at 0 and the first interior row [exists]
*     comb          xa - xb = s: 0 on I, -(1 + |x2|) on Z, 1 + |x2| on O [infinite]
*     comb1         comb with the first interior row at s = 0.5 [exists]
*     nc1           row 1 repeated first with x1 = -200 and y = 0 [exists]
*     nc2           nc1 with x1 multiplied by 1e5 [exists]
*   The outcome
*     y_hi, y_lo    row 1 at 1.2, or -0.1; y_pct the outcome x 100 (rejected)
*     y_eps_hi      row 1 at 1 + 1e-9 (fracreg accepts it; the module rejects
*                   it, so no fracml fit); y_eps_lo row 1 at -1e-9
*     y_bin         1(stock_share >= 0.25): binary [exists]; also logit and
*                   probit with robust SEs
*     y_c0, y_c1, y_c03   constant 0, 1 and 0.3 (rejected)
*     y_int         0.01 + 0.98 stock_share: no rows at 0 or 1 [exists]
*   The model
*     no_pred       no predictors: robust, clustered, model-based (fracreg's
*                   e(V_modelbased), recorded beside e(V)) and weighted
*                   clustered [exists]
*     collinear     x3 = x1 + x2, placed last [exists]
*     few_clust     clusters g3, g5 and g6 (1 + mod(cluster_id, k)) [exists]
*     x1_miss       x1 missing in rows 1-25 [exists]
*   Weights (weighted clustered)
*     w_miss, w_zero, w_neg, w_all   missing (rows 26-45), zero (46-65) and
*                   negative (66-85) weights, and all three; and w_kept, the
*                   fit on the rows with a positive weight (the module's
*                   result) [w_kept exists; the others are fracreg's behavior]
*
* Results file: one row per value, with the columns case, model (fracreg,
* fracml, logit, probit), link, se_type (robust, cluster, oim), weights (none
* or the weight variable), tol (default, tight), cluster (the cluster
* variable), block, term, col, quantity, value (double) and strvalue. Block
* msg: the lines a fit printed that are warnings, notes or error messages, as
* quoted, its counts of "(not concave)" and "(backed up)" iteration lines, and
* last_line when the return code is not 0. Block fit: rc, the e() scalars,
* exists (the theory's classification), chi2type, vce, omitted, rank_V,
* max_abs_b, max_se, seconds, and for fracml max_gradient, std_gradient and polish_steps;
* recorded after an error only if e(b) was posted (posted_after_error = 1).
* Block coef: r(table)'s b, se, z, pvalue, ll, ul, and for fracreg se_mb, the
* SEs from e(V_modelbased). Block data: each edge variable's count and sum.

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
local target "`refdir'/stata_fracreg_edge_behavior.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/38_stata_fractional_edge.log", replace text name(fr)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tight tolerances: `TOL'; reference folder `refdir'"
which fracreg
which _fractional_estimates
do validation/38a_stata_fractional_ml.do

capture frame drop F_edge
frame create F_edge str24 case str8 model str8 link str8 se_type str10 weights str8 tol str10 cluster ///
    str6 block str40 term str40 col str24 quantity double value str244 strvalue

* Labels of the current fit: case, model, link, se_type, weights, tol, cluster
capture program drop setc
program define setc
    args case model link se wt tol cl
    global C_case "`case'"
    global C_model "`model'"
    global C_link "`link'"
    global C_se "`se'"
    global C_wt "`wt'"
    global C_tol "`tol'"
    global C_cl "`cl'"
end

capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_model") ("$C_link") ("$C_se") ("$C_wt") ("$C_tol") ("$C_cl") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* The canonical name of a column of r(table): the equation dropped, factor
* levels as <level>.<factor>
capture program drop canon
program define canon, rclass
    args t
    local nm "`t'"
    if ustrregexm("`nm'", "^[^:]*:(.*)$") local nm = ustrregexs(1)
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|completely determined|predict|not allowed|omitted|cannot be computed|invalid|does not vary|interval|negative|r\([0-9]+\);)") {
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

* Run the command line after the classification (1 if the estimate exists,
* 0 if not, . if the case is a rejection) under capture noisily and record it
* (script 21's efit). The script's log is off while the command runs; the
* coefficient table and the messages are shown afterwards.
capture program drop efit
program define efit
    gettoken exists 0 : 0
    display as text _n "==== $C_case ($C_model, $C_link, $C_se, $C_wt, $C_tol): `0'"
    tempfile msgfile
    tempname T B
    ereturn clear
    rclear
    timer clear 1
    timer on 1
    quietly log off fr
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    capture matrix `T' = r(table)
    quietly log close msgs
    quietly log on fr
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
        assert `posted'
        quietly ereturn display
        matrix `T' = r(table)
    }
    matrix `B' = e(b)
    post_table coef `T'
    if "`e(cmd)'" == "fracreg" {
        tempname VM
        matrix `VM' = e(V_modelbased)
        local names : colfullnames `B'
        forvalues j = 1/`=colsof(`B')' {
            local tj : word `j' of `names'
            canon `tj'
            prow coef "`r(name)'" "" se_mb sqrt(`VM'[`j',`j'])
        }
    }
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank converged ic rc max_gradient std_gradient polish_steps {
        prow fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce cmd {
        prow fit "" "" `s' . "`e(`s')'"
    }
    local names : colfullnames `B'
    local omitted ""
    foreach t of local names {
        if ustrregexm("`t'", "(^|:)[0-9]*o\.") local omitted "`omitted' `t'"
    }
    local omitted = strtrim("`omitted'")
    prow fit "" "" omitted . "`omitted'"
    mata: st_numscalar("E_RANK_V", rank(st_matrix("e(V)"))); ///
        st_numscalar("E_MAXB", max(abs(st_matrix("e(b)")))); ///
        st_numscalar("E_MAXSE", max(sqrt(diagonal(st_matrix("e(V)")))))
    prow fit "" "" rank_V scalar(E_RANK_V)
    prow fit "" "" max_abs_b scalar(E_MAXB)
    prow fit "" "" max_se scalar(E_MAXSE)
    display as text "  N = " e(N) ", converged = " e(converged) ", iterations = " e(ic) ", rank of e(V) = " ///
        scalar(E_RANK_V) " of " colsof(`B') ", max |b| = " %12.4g scalar(E_MAXB) ", max SE = " %12.4g scalar(E_MAXSE) ///
        "; ll = " %21.0g e(ll) "; omitted:`omitted'"
    ereturn display
end

* fracreg at both tolerances and, when the estimate exists, fracml (tight).
* Arguments: case, exists, link, se type, the weight variable ("" for none),
* the cluster variable ("" for none), then the varlist, `if' and the like.
capture program drop fcase
program define fcase
    gettoken case 0 : 0
    gettoken exists 0 : 0
    gettoken link 0 : 0
    gettoken se 0 : 0
    gettoken wv 0 : 0
    gettoken cl 0 : 0
    local wexp ""
    if "`wv'" != "" local wexp "[pweight = `wv']"
    local vce = cond("`se'" == "cluster", "vce(cluster `cl')", "vce(robust)")
    local wlab = cond("`wv'" == "", "none", "`wv'")
    local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    gettoken vars rest : 0, parse(",")
    local vars = strtrim("`vars'")
    local ifin ""
    if ustrregexm("`vars'", "^(.*) (if .*)$") {
        local ifin = ustrregexs(2)
        local vars = ustrregexs(1)
    }
    setc `case' fracreg `link' `se' `wlab' default `cl'
    efit `exists' fracreg `link' `vars' `wexp' `ifin', `vce'
    setc `case' fracreg `link' `se' `wlab' tight `cl'
    efit `exists' fracreg `link' `vars' `wexp' `ifin', `vce' `TOL' iterate(1000)
    if "`exists'" == "1" {
        setc `case' fracml `link' `se' `wlab' tight `cl'
        efit `exists' fracml `vars' `wexp' `ifin', link(`link') `vce' tolopts(`TOL')
    }
end

* -------------------------------------------------------------------- data
use "validation/data/sim_fractional.dta", clear
generate long row = _n
generate byte Z = stock_share == 0
generate byte O = stock_share == 1
generate byte I = !Z & !O
bysort Z O (row): generate long rk = _n
sort row
tabulate Z O
generate double xz = cond(Z, 0, exp(x1))
generate double xp = cond(Z, exp(x2), 0)
generate double xs = cond(I, 0, cond(Z, -exp(x1), exp(x2)))
generate double xs1 = cond(I & rk == 1, 0.5, xs)
generate byte fz = cond(Z & rk <= 40, 4, f1)
generate byte fo = cond(O & rk <= 30, 4, f1)
generate byte fm = cond((Z | O) & rk <= 20, 4, f1)
generate byte fb = cond(Z & rk <= 20, 4, cond(O & rk <= 20, 5, f1))
generate byte fr = cond((Z & rk <= 40) | (I & rk == 1), 4, f1)
generate double s = cond(I, 0, cond(Z, -(1 + abs(x2)), 1 + abs(x2)))
generate double s1 = cond(I & rk == 1, 0.5, s)
generate double xa = x1 + 0.5 * s
generate double xb = x1 - 0.5 * s
generate double xa1 = x1 + 0.5 * s1
generate double xb1 = x1 - 0.5 * s1
generate double y_hi = cond(row == 1, 1.2, stock_share)
generate double y_lo = cond(row == 1, -0.1, stock_share)
generate double y_pct = 100 * stock_share
generate double y_eps_hi = cond(row == 1, 1 + 1e-9, stock_share)
generate double y_eps_lo = cond(row == 1, -1e-9, stock_share)
generate byte y_bin = stock_share >= 0.25
generate byte y_c0 = 0
generate byte y_c1 = 1
generate double y_c03 = 0.3
generate double y_int = 0.01 + 0.98 * stock_share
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
foreach v in stock_share xz xp xs xs1 fz fo fm fb fr s s1 xa xb xa1 xb1 y_hi y_lo y_pct y_eps_hi y_eps_lo y_bin y_int ///
    x1_miss x3 g3 g5 g6 w_miss w_zero w_neg w_all {
    quietly summarize `v'
    prow data "`v'" "" n r(N)
    prow data "`v'" "" sum r(sum)
}
foreach v in fz fo fm fb fr {
    tabulate `v' Z if !I
}

* ------------------------------------------------------------------ fits
foreach link in logit probit {
    display as text _n "================ `link'"
    * Separation and its negative controls
    fcase x_zero_at0 1 `link' robust "" "" stock_share xz x2 i.f1 if stock_share < 1
    fcase x_zero_int 0 `link' robust "" "" stock_share xp x1 x2 i.f1
    fcase x_split 0 `link' robust "" "" stock_share xs x1 x2 i.f1
    fcase x_split1 1 `link' robust "" "" stock_share xs1 x1 x2 i.f1
    fcase x_split_noint 0 `link' robust "" "" stock_share xs x1 x2 i.f1 if !I
    setc x_split_noint `link' `link' robust none tight ""
    efit . `link' stock_share xs x1 x2 i.f1 if !I, vce(robust) `TOL'
    fcase f_zero 0 `link' robust "" "" stock_share x1 x2 i.fz
    fcase f_zero_kept 1 `link' robust "" "" stock_share x1 x2 i.fz if fz != 4
    fcase f_one 0 `link' robust "" "" stock_share x1 x2 i.fo
    fcase f_one_kept 1 `link' robust "" "" stock_share x1 x2 i.fo if fo != 4
    fcase f_mixed01 1 `link' robust "" "" stock_share x1 x2 i.fm
    fcase f_both 0 `link' robust "" "" stock_share x1 x2 i.fb
    fcase f_both_kept 1 `link' robust "" "" stock_share x1 x2 i.fb if fb < 4
    fcase f_rare 1 `link' robust "" "" stock_share x1 x2 i.fr
    fcase comb 0 `link' robust "" "" stock_share xa xb x2 i.f1
    fcase comb1 1 `link' robust "" "" stock_share xa1 xb1 x2 i.f1
    * The outcome
    foreach v in y_hi y_lo y_pct y_eps_lo y_c0 y_c1 y_c03 {
        setc `v' fracreg `link' robust none default ""
        efit . fracreg `link' `v' x1 x2 i.f1, vce(robust)
    }
    setc y_eps_hi fracreg `link' robust none default ""
    efit . fracreg `link' y_eps_hi x1 x2 i.f1, vce(robust)
    setc y_eps_hi fracreg `link' robust none tight ""
    efit . fracreg `link' y_eps_hi x1 x2 i.f1, vce(robust) `TOL' iterate(1000)
    fcase y_bin 1 `link' robust "" "" y_bin x1 x2 i.f1
    setc y_bin `link' `link' robust none tight ""
    efit 1 `link' y_bin x1 x2 i.f1, vce(robust) `TOL'
    fcase y_int 1 `link' robust "" "" y_int x1 x2 i.f1
    * The model
    fcase no_pred 1 `link' robust "" "" stock_share
    fcase no_pred 1 `link' cluster "" cluster_id stock_share
    fcase no_pred 1 `link' cluster w cluster_id stock_share
    fcase collinear 1 `link' robust "" "" stock_share x1 x2 i.f1 x3
    foreach g in g3 g5 g6 {
        fcase few_clust 1 `link' cluster "" `g' stock_share x1 x2 i.f1
    }
    fcase x1_miss 1 `link' robust "" "" stock_share x1_miss x2 i.f1
    * Weights, weighted clustered: fracreg's behavior, and the module's fit
    foreach v in w_miss w_zero w_neg w_all {
        setc `v' fracreg `link' cluster `v' default cluster_id
        efit . fracreg `link' stock_share x1 x2 i.f1 [pweight = `v'], vce(cluster cluster_id)
    }
    fcase w_kept 1 `link' cluster w cluster_id stock_share x1 x2 i.f1 if w_all > 0 & !missing(w_all)
}

* nc1 and nc2: row 1 repeated first with x1 = -200 and stock_share = 0
preserve
expand 2 if row == 1, generate(dup)
replace x1 = -200 if dup
replace stock_share = 0 if dup
gsort -dup row
generate double x1e5 = x1 * 1e5
foreach link in logit probit {
    fcase nc1 1 `link' robust "" "" stock_share x1 x2 i.f1
    fcase nc2 1 `link' robust "" "" stock_share x1e5 x2 i.f1
}
restore

frame F_edge {
    compress
    save "`target'"
}
display as text "wrote `target'"
display as text _n "Done: " c(current_date) " " c(current_time)
log close fr
