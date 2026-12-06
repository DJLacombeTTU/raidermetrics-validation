* 30_stata_multinomial_edge.do
*
* Stata's mlogit and mprobit in the multinomial regression analysis's edge
* cases (MULTINOMIAL_SPEC.md, Section 4, script 30; Section 5, test 4), on
* validation/data/sim_multinomial.dta (outcome mode: Car, Bus, Train, Walk).
* It runs once: its results file is a reference file, written without
* replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\30_stata_multinomial_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Writes  stata_mnreg_edge_behavior.dta in validation/reference, or in the
*         folder named by the environment variable RAIDERMETRICS_REF_DIR
*         when it is set (a dry run or a verification); the do-file stops if
*         the file exists there
*         validation/output/30_stata_multinomial_edge.log
*         validation/output/30_sim_multinomial_edge.dta (the data with the
*         edge variables, for the R tests and script 30b)
*         With RAIDERMETRICS_REF_DIR set, the log and the data go to that folder
*         too (a rerun, which leaves the committed files untouched).
*
* Every fit is at tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14), the
* probit at intpoints(100) (MULTINOMIAL_SPEC.md, MD4); Stata's default
* iteration limit (300) is kept, so a case that does not converge records
* what Stata reports after 300 iterations.
*
* The machinery is script 21's (as adapted in script 28, part h): for every
* fit, the return code (rc), the lines it printed that are warnings, notes or
* errors (msg block, line1, line2, ...), its counts of "(not concave)" and
* "(backed up)" iterations, and, when rc is not 0, the last line printed
* (last_line); block fit and block coef are recorded when rc is 0 or when the
* command still posted e(b), e(V) and e(cmd) (posted_after_error = 1). e()
* and r() are cleared before each fit, and r(table) is copied before anything
* else reads r().
*
* Every edge variable is a deterministic function of the data's columns, the
* row order and uniforms drawn here with seed 35261030 (Stata's generator;
* MULTINOMIAL_SPEC.md, Section 4, seed blocks), and is saved with the data.
*
* Cases (each for mlogit and mprobit unless marked)
*   Separation, the 15 cases of MULTINOMIAL_SPEC.md, Section 1 (theory:
*   infinite, or a finite negative control)
*     x_rest    x separates Walk from the other outcomes (complete)       infinite
*     x_restq   the same, 10 rows of each side tied at 1 (quasi)          infinite
*     x_block   x separates {Car, Bus} from {Train, Walk}                 infinite
*     x_pb      x separates Bus from Car (the base) only                  finite
*     x_pn      x separates Bus from Train only                           finite
*     f_one     a level (code 4) of 40 rows, all Bus                      infinite
*     f_never   a level of 120 rows, never Walk                           infinite
*     f_nobase  a level of 120 rows, never Car (the base)                 infinite
*     f_refnw   the reference level (Low income) never Walk               infinite
*     f_rare    a level with 30 rows of Car, Bus and Train and 1 of Walk  finite
*     f_single  a level of one row                                        infinite
*     comb      Walk exactly when x1 + x2 > its 80th percentile           infinite
*     cpair     among Car and Bus rows, Bus exactly when x1 + x2 > 0      finite
*     nc1       row 1 duplicated with x1 = 200 and Walk                   finite
*     nc2       nc1 with x1 multiplied by 1e5                             finite
*   The outcome
*     empty     the rows with mode != Train (Train empty)
*     two_cat   two categories (1 + (mode >= 3))
*     const     one category
*     many11, many31   11 and 31 categories (cut from a uniform)
*   Rows, weights and the model
*     x1_miss   x1 missing in rows 1-25
*     w_zero, w_neg   zero weights (rows 46-65), negative weights (66-85),
*               weighted clustered
*     few_clust clusters g3 and g5 (3 and 5 clusters): the clustered e(V)'s
*               rank and the model test's df
*     collinear x3 = x1 + x2, placed last
*     no_pred   no predictors: OIM, robust, clustered, weighted clustered
*
* Results file: one row per value, with the columns case, model (mlogit,
* mprobit), se_type, weights, block, term, col, quantity, value (double) and
* strvalue, as script 21's.

version 19
clear all
set more off
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local outdir "validation/output"
if "`refdir'" != "" local outdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
local target "`refdir'/stata_mnreg_edge_behavior.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/30_stata_multinomial_edge.log", replace text name(edge)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tolerances: `TOL'; probit intpoints(100); reference folder `refdir'"
which mlogit
which mprobit

capture frame drop F_edge
frame create F_edge str24 case str8 model str8 se_type str8 weights str6 block str60 term str40 col str24 quantity double value str244 strvalue

capture program drop setc
program define setc
    args case model se wt
    global C_case "`case'"
    global C_model "`model'"
    global C_se "`se'"
    global C_wt "`wt'"
end

capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_model") ("$C_se") ("$C_wt") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

capture program drop post_table
program define post_table
    args block T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            prow `block' "`tj'" "" `q' `T'[`i',`j']
        }
    }
end

* The messages a command printed (script 21's emsgs)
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|completely determined|predict|not allowed|categories|does not vary|too few|outcomes|omitted|cannot be computed|too many|negative weights|excessive|r\([0-9]+\);)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            prow msg "" "" line`k' . `"`macval(t)'"'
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

* Run the command line `0' and record it (script 21's efit, for mlogit and
* mprobit): rc, the messages, and, when rc is 0 or e(b) was still posted,
* r(table), the e() results, the omitted terms, the rank of e(V), e(out), and
* the largest |b| and SE among the coefficients that are not omitted
capture program drop efit
program define efit
    display as text _n "==== $C_case ($C_model, $C_se, $C_wt): `0'"
    tempfile msgfile
    tempname T B
    ereturn clear
    rclear
    quietly log using "`msgfile'.log", text name(msgs) replace
    timer clear 9
    timer on 9
    capture noisily `0'
    local rc = _rc
    timer off 9
    capture matrix `T' = r(table)
    quietly log close msgs
    quietly timer list 9
    local secs = r(t9)
    prow fit "" "" rc `rc'
    prow fit "" "" seconds `secs'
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
    assert !missing(rownumb(`T', "b"))
    matrix `B' = e(b)
    post_table coef `T'
    foreach s in N N_clust ll chi2 df_m p rank k_out converged ic baseout {
        prow fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce wtype {
        prow fit "" "" `s' . "`e(`s')'"
    }
    local names : colfullnames `B'
    local omitted ""
    foreach t of local names {
        if ustrregexm("`t'", "(^|:)[0-9]*o\.") local omitted "`omitted' `t'"
    }
    local omitted = strtrim("`omitted'")
    prow fit "" "" omitted . "`omitted'"
    mata: st_numscalar("E_RANK_V", rank(st_matrix("e(V)")))
    prow fit "" "" rank_V scalar(E_RANK_V)
    tempname C
    capture matrix `C' = e(out)
    if _rc == 0 {
        forvalues j = 1/`=colsof(`C')' {
            prow fit "`j'" "" out `C'[1,`j']
        }
    }
    _ms_omit_info `B'
    tempname OM
    matrix `OM' = r(omit)
    mata: OM = st_matrix("`OM'"); TT = st_matrix("`T'"); keep = selectindex(!OM); ///
        st_numscalar("E_MAXB", max(abs(TT[1, keep]))); st_numscalar("E_MAXSE", max(TT[2, keep]))
    prow fit "" "" max_abs_b scalar(E_MAXB)
    prow fit "" "" max_se scalar(E_MAXSE)
    display as text "  N = " e(N) ", k_out = " e(k_out) ", converged = " e(converged) ", iterations = " e(ic) ", rank of e(V) = " ///
        scalar(E_RANK_V) " of " colsof(`B') "; max |b| = " %10.4g scalar(E_MAXB) ", max se = " %10.4g scalar(E_MAXSE) ///
        "; `e(chi2type)' chi2(" e(df_m) ") = " %12.0g e(chi2) "; " %7.1f `secs' " s; omitted:`omitted'"
end

* Record a variable's row count and sum, so the R tests can confirm their copy
capture program drop edata
program define edata
    args v
    quietly count if !missing(`v')
    local n = r(N)
    quietly summarize `v', meanonly
    global C_case "data"
    global C_model ""
    global C_se ""
    global C_wt ""
    prow data "`v'" "" n `n'
    prow data "`v'" "" sum r(sum)
end

* --------------------------------------------------------------- the data
use "validation/data/sim_multinomial.dta", clear
assert _N == 2000
generate long row = _n
set seed 35261030
generate double u_e = runiform()
generate double u_m = runiform()
generate long c4 = sum(mode == 4)
generate long cn4 = sum(mode != 4)
generate long c2 = sum(mode == 2)
generate long cne4 = sum(mode != 4)
generate long cne1 = sum(mode != 1)
forvalues j = 1/4 {
    generate long cy`j' = sum(mode == `j')
}
generate double x_rest = cond(mode == 4, 1 + u_e, u_e)
generate double x_restq = x_rest
replace x_restq = 1 if (mode == 4 & c4 <= 10) | (mode != 4 & cn4 <= 10)
generate double x_block = cond(mode <= 2, u_e, 1 + u_e)
generate double x_pb = cond(mode == 1, u_e, cond(mode == 2, 1 + u_e, 2 * u_e))
generate double x_pn = cond(mode == 2, u_e, cond(mode == 3, 1 + u_e, 2 * u_e))
generate byte f_one = cond(mode == 2 & c2 <= 40, 4, f1)
generate byte f_never = cond(mode != 4 & cne4 <= 120, 4, f1)
generate byte f_nobase = cond(mode != 1 & cne1 <= 120, 4, f1)
generate byte f_refnw = cond(f1 == 1 & mode == 4, 2, f1)
generate byte f_rare = cond((mode == 1 & cy1 <= 30) | (mode == 2 & cy2 <= 30) | (mode == 3 & cy3 <= 30) | (mode == 4 & cy4 <= 1), 4, f1)
generate byte f_single = cond(_n == 1, 4, f1)
generate double s12 = x1 + x2
_pctile s12, p(80)
local q80 = r(r1)
generate byte y_comb = cond(s12 > `q80', 4, cond(mode == 4, 1 + mod(_n, 3), mode))
generate byte y_cpair = cond(mode <= 2, cond(s12 > 0, 2, 1), mode)
label values y_comb y_cpair mode
generate byte y_empty = mode if mode != 3
label values y_empty mode
generate byte y2 = 1 + (mode >= 3)
generate byte y_const = 1
egen byte y_many11 = cut(u_m), group(11)
egen byte y_many31 = cut(u_m), group(31)
generate double x1_miss = cond(_n <= 25, ., x1)
generate double w_zero = cond(inrange(_n, 46, 65), 0, w)
generate double w_neg = cond(inrange(_n, 66, 85), -w, w)
generate byte g3 = 1 + mod(cluster_id, 3)
generate byte g5 = 1 + mod(cluster_id, 5)
generate double x3 = x1 + x2
foreach v in f_one f_never f_nobase f_refnw f_rare f_single y_comb y_cpair {
    tabulate `v' mode
}
foreach v in u_e u_m x_rest x_restq x_block x_pb x_pn f_one f_never f_nobase f_refnw f_rare f_single y_comb y_cpair y_empty y2 y_many11 y_many31 x1_miss w_zero w_neg g3 g5 x3 {
    edata `v'
}
save "`outdir'/30_sim_multinomial_edge.dta", replace

* ---------------------------------------------------------------- the fits
foreach m in mlogit mprobit {
    local O "baseoutcome(1) `TOL'"
    if "`m'" == "mprobit" local O "baseoutcome(1) intpoints(100) `TOL'"
    * Separation
    foreach v in x_rest x_restq x_block x_pb x_pn {
        setc `v' `m' oim ""
        efit `m' mode x1 x2 i.f1 `v', `O'
    }
    foreach v in f_one f_never f_nobase f_refnw f_rare f_single {
        setc `v' `m' oim ""
        efit `m' mode x1 x2 i.`v', `O'
    }
    setc comb `m' oim ""
    efit `m' y_comb x1 x2 i.f1, `O'
    setc cpair `m' oim ""
    efit `m' y_cpair x1 x2 i.f1, `O'
    * The fits without the level's rows (the module's result for an omitted level)
    setc f_one_drop `m' oim ""
    efit `m' mode x1 x2 i.f_one if f_one != 4, `O'
    setc f_single_drop `m' oim ""
    efit `m' mode x1 x2 i.f_single if f_single != 4, `O'
    preserve
    expand 2 in 1, generate(dup)
    replace x1 = 200 if dup
    replace mode = 4 if dup
    setc nc1 `m' oim ""
    efit `m' mode x1 x2 i.f1, `O'
    generate double x1e5 = x1 * 1e5
    setc nc2 `m' oim ""
    efit `m' mode x1e5 x2 i.f1, `O'
    restore
    * The outcome
    setc empty `m' oim ""
    efit `m' y_empty x1 x2 i.f1, `O'
    setc two_cat `m' oim ""
    efit `m' y2 x1 x2 i.f1, `O'
    setc const `m' oim ""
    efit `m' y_const x1 x2 i.f1, `O'
    setc many11 `m' oim ""
    efit `m' y_many11 x1 x2 i.f1, `O'
    setc many31 `m' oim ""
    efit `m' y_many31 x1 x2 i.f1, `O'
    * Rows, weights and the model
    setc x1_miss `m' oim ""
    efit `m' mode x1_miss x2 i.f1, `O'
    setc w_zero `m' cluster w_zero
    efit `m' mode x1 x2 i.f1 [pweight = w_zero], vce(cluster cluster_id) `O'
    setc w_neg `m' cluster w_neg
    efit `m' mode x1 x2 i.f1 [pweight = w_neg], vce(cluster cluster_id) `O'
    setc w_kept `m' cluster w
    efit `m' mode x1 x2 i.f1 [pweight = w] if w_zero > 0 & w_neg > 0, vce(cluster cluster_id) `O'
    setc few_clust3 `m' cluster ""
    efit `m' mode x1 x2 i.f1, vce(cluster g3) `O'
    setc few_clust5 `m' cluster ""
    efit `m' mode x1 x2 i.f1, vce(cluster g5) `O'
    setc collinear `m' oim ""
    efit `m' mode x1 x2 i.f1 x3, `O'
    foreach c in oim robust cluster pw_cluster {
        local se = subinstr("`c'", "pw_", "", 1)
        local wexp = cond("`c'" == "pw_cluster", "[pweight = w]", "")
        local wt = cond("`c'" == "pw_cluster", "w", "")
        local vce = cond("`se'" == "cluster", "vce(cluster cluster_id)", "vce(`se')")
        setc no_pred `m' `se' "`wt'"
        efit `m' mode `wexp', `vce' `O'
    }
}

frame F_edge: save "`target'"
display as text "wrote `target'"
log close edge
