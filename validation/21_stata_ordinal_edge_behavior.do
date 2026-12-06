* 21_stata_ordinal_edge_behavior.do
*
* Stata's ologit, oprobit, brant and gologit2 in the ordered regression
* analysis's edge cases (ORDINAL_SPEC.md, Section 4, script 21; Section 5,
* test 4), for both the proportional odds model (O3) and the generalized
* model (O3g). It runs once: its results file is a reference file, written
* without replace, and never modified afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\21_stata_ordinal_edge_behavior.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons, as script 22: SPost13's brant and gologit2 from
* the ado folder (RAIDERMETRICS_STATA_ADO, by default
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado;
* validation/stata_ado_lib.do), put
* first on the ado-path with adopath ++ (both are installed there by the
* setup in ORDINAL_SPEC.md, "Installing the commands on a new machine").
* The do-file stops unless both are read from the ado folder and
* brant.ado's and gologit2.ado's SHA-256 are the values ORDINAL_SPEC
* records (computed with Windows' certutil), and it installs nothing.
*
* Reads   validation/data/sim_ordinal.dta and validation/data/sim_ordinal_npo.dta
*         (written by script 20)
* Writes  validation/output/21_stata_ordinal_edge_behavior.log
*         validation/reference/stata_ordreg_edge_behavior.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Every edge variable is a deterministic function of the data's columns and
* row order, so the R tests rebuild it. For each one the file records its
* row count and sum (block data), or its count in each category, so the tests
* can confirm that their copy is Stata's.
*
* Cases (data sim_ordinal unless marked npo). Each fit is ologit and oprobit
* unless marked; OIM unless marked. "default" and "tight" are Stata's default
* tolerances and tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14).
*   The outcome
*     two_cat     y2 = 1 + (y_ord >= 4): two categories (the module rejects)
*     const       y_const = 1: one category
*     recode      y_half = y_ord / 2 + 0.25, y_gap = y_ord^2, y_neg = y_ord - 3:
*                 the same fit as y_ord
*     empty_cat   y_ord on the rows with y_ord != 3: category 3 is empty
*     many_cat    y25 and y120 (25 and 120 distinct values): ologit, oprobit;
*                 gologit2 y25 with npl(x2), without and with force (O3g)
*   Perfect prediction by a factor level
*     f_low       a level (code 4) whose rows are all in category 1
*     f_high      a level (code 4) whose rows are all in category 5
*     f_low0      the reference level (code 0) in category 1 only
*     f_high0     the reference level (code 0) in category 5 only
*                 each at default and tight tolerances, and the fit without
*                 that level's rows (the module's result), tight
*     f_mid       a level (code 4) confined to category 3: a finite MLE; with
*                 brant, detail, whose binary logits that level separates
*   Separation by covariates
*     x_low       x_low separates category 1 from the rest (a negative
*                 control: the MLE is finite); x_high, category 5
*     x_ord       x_ord orders every category (complete)
*     x_quasi     x_quasi orders every category, with a tie between
*                 categories 2 and 3 (quasi-complete)
*     comb        y_comb, ordered by x1 + x2 (complete, by a combination)
*     comb_q      y_qc, by round(x1) + round(x2), with ties (quasi-complete)
*     both at default and tight tolerances
*   Negative controls for the combination rule
*     nc1         row 1 duplicated (first) with x1 = 120 and y_ord = 5: one row
*                 whose own-category probability is numerically 1
*     nc2         nc1 with x1 multiplied by 1e5
*   The model
*     no_pred     no predictors: OIM, robust, clustered, weighted clustered
*     collinear   x3 = x1 + x2, placed last
*     few_clust   clusters g3, g5 and g6 (3, 5 and 6 clusters): a
*                 rank-deficient clustered e(V) and the model test's df
*     one_clust   a single cluster
*   Rows and weights
*     x1_miss     x1 missing in rows 1-25
*     w_miss, w_zero, w_neg, w_all   missing (rows 26-45), zero (46-65) and
*                 negative (66-85) weights, and all three, weighted clustered;
*                 and the fit on the rows the module keeps
*     w_oim       [pweight = w] with vce(oim), and with no vce()
*     w_times10   10 w, robust and clustered
*     w_one       all weights 1, robust and clustered (against unweighted)
*     empty       no rows: if x1 > 100
*   The generalized model (O3g), gologit2
*     gsep_x_low_npl, gsep_x_low_full   x_low with npl(x_low), and fully
*                 generalized: x_low separates the split y > 1 only, so its
*                 equation-1 coefficient is unbounded once it varies
*     gsep_f_mid_npl, gsep_f_mid_full   f_mid as indicators fm2, fm3, fm4 with
*                 npl(fm2 fm3 fm4), and fully generalized: fm4's rows lie
*                 wholly above or below every split; gologit2's handling is
*                 recorded for O3g
*                 each for logit and probit, at default and tight tolerances
*     neg150      npo, rows 1-150, fully generalized: rows with a negative
*                 predicted probability, or gologit2's error
*     cross       npo, y_cross, an outcome whose cumulative curves cross,
*                 fully generalized on x2: rows with a negative predicted
*                 probability
*                 both for logit and probit, at default and tight tolerances
*
* Results file: one row per value, with the columns case, data (ord, npo),
* model (the command), link, se_type (oim, robust, cluster), weights (none or
* the weight variable), tol (default, tight), block, term, col, quantity,
* value (double) and strvalue. Block msg holds, for every fit and for brant,
* the lines it printed that are warnings, notes or error messages, as quoted
* (line1, line2, ... in strvalue; a line Stata wrapped is joined first), its
* counts of "(not concave)" and "(backed up)" iteration lines, and, when the
* return code is not 0, the last line it printed (last_line: the error
* message). Block fit holds rc (the return code), the e() scalars, chi2type
* and vce, omitted (the omitted terms), rank_V (the rank of e(V)), and cat
* (e(cat), by position). When the return code is not 0, these and block coef
* are recorded only if the command still posted e(b) (ml-based commands do
* after r(430)), marked by posted_after_error = 1. Block coef holds r(table):
* b, se, z, pvalue, ll, ul, with the canonical names of script 22 (x1, 2.f1,
* cut1; eq<j>:x1 for gologit2). Block brant holds brant, detail's results.
* Block neg holds the count of in-sample rows with a negative predicted
* probability (gologit2).

version 19
clear all
set more off
* Lines up to 255 characters are not wrapped, so messages are logged whole
set linesize 255

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local refdir : env RAIDERMETRICS_REF_DIR
local outdir "validation/output"
if "`refdir'" != "" local outdir = subinstr("`refdir'", "\", "/", .)
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
local target "`refdir'/stata_ordreg_edge_behavior.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/21_stata_ordinal_edge_behavior.log", replace text name(edge)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tight tolerances: `TOL'"

* ---------------------------------------------------------------- packages
include "validation/stata_ado_lib.do"
rm_check_ado gologit2 "`sha_gologit2'" "`adodir'"
which brant
which gologit2
foreach cmd in brant gologit2 {
    quietly findfile `cmd'.ado
    display as text "  `cmd' is read from `r(fn)'"
    if "`cmd'" != "brant" assert strpos(subinstr("`r(fn)'", "\", "/", .), "`adodir'") == 1
}
* SPost13's brant comes from the tools folder, at the version ORDINAL_SPEC.md
* records ("The user-written commands"): the do-file stops unless brant.ado is
* read from there and its SHA-256, computed with Windows' certutil, is the
* recorded value.
local brant_sha256 "85c707ca157e57cb95429c0df4b84945805884327c4de6e5250b9c492b37733f"
quietly findfile brant.ado
local brant_fn = subinstr("`r(fn)'", "\", "/", .)
if strpos("`brant_fn'", "`adodir'") != 1 {
    display as error "brant is read from `brant_fn', not from `adodir'."
    display as error "Install SPost13 there as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
    exit 601
}
tempfile brant_hash
tempname brant_fh
shell certutil -hashfile "`brant_fn'" SHA256 > "`brant_hash'"
local brant_got ""
capture file open `brant_fh' using "`brant_hash'", read text
if _rc == 0 {
    file read `brant_fh' brant_line
    file read `brant_fh' brant_line
    file close `brant_fh'
    local brant_got = lower(subinstr(strtrim(`"`brant_line'"'), " ", "", .))
}
if "`brant_got'" != "`brant_sha256'" {
    display as error "brant.ado (`brant_fn') has SHA-256 `brant_got', not the recorded `brant_sha256'."
    display as error "Install SPost13 4.0.0 into `adodir' as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
    exit 9
}
display as text "  brant.ado's SHA-256 is the recorded value"

capture frame drop F_edge
frame create F_edge str24 case str4 data str12 model str8 link str8 se_type str10 weights str8 tol ///
    str6 block str40 term str40 col str24 quantity double value str244 strvalue

* Labels of the current fit: case, data, model, link, se_type, weights, tol
capture program drop setc
program define setc
    args case data model link se wt tol
    global C_case "`case'"
    global C_data "`data'"
    global C_model "`model'"
    global C_link "`link'"
    global C_se "`se'"
    global C_wt "`wt'"
    global C_tol "`tol'"
end

* Post one row, labeled with the current fit. `value' must be an expression
* without spaces.
capture program drop prow
program define prow
    args block term col quantity value strvalue
    frame post F_edge ("$C_case") ("$C_data") ("$C_model") ("$C_link") ("$C_se") ("$C_wt") ("$C_tol") ///
        ("`block'") ("`term'") ("`col'") ("`quantity'") (`value') (`"`strvalue'"')
end

* The canonical name of a column of r(table), as in script 22. $G_EQS holds
* gologit2's equation names in order (empty for ologit and oprobit).
capture program drop canon
program define canon, rclass
    args t
    local eq ""
    local nm "`t'"
    if ustrregexm("`t'", "^([^:]*):(.*)$") {
        local eq = ustrregexs(1)
        local nm = ustrregexs(2)
    }
    if ustrregexm("`nm'", "^([0-9]+)[a-z]*\.(.+)$") local nm = ustrregexs(1) + "." + ustrregexs(2)
    if "`eq'" == "/" | substr("`nm'", 1, 1) == "/" {
        return local name = subinstr("`nm'", "/", "", 1)
        exit
    }
    local eqs "$G_EQS"
    if "`eqs'" != "" & "`eq'" != "" {
        local j : list posof "`eq'" in eqs
        assert `j' > 0
        return local name "eq`j':`nm'"
        exit
    }
    return local name "`nm'"
end

* Post the rows b, se, z, pvalue, ll and ul of the matrix `T' (an r(table))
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

* The messages a command printed, from the text log `file' of its run: every
* line that is a warning, a note or an error message, as quoted (block msg,
* quantity line<k>, the text in strvalue, double quotes shown as '), the
* number of iteration lines marked "(not concave)" and "(backed up)", and,
* when the return code `rc' is not 0, the last line printed (last_line, the
* error message). A line Stata wrapped is joined first: its continuation
* lines begin "> ". emsgs replaces r(), so results are read before it runs.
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
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|completely determined|predicted probabilit|not allowed|categories|conformability|can be retained|cannot be computed|r\([0-9]+\);)") {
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

* Clear r(): an r-class program that returns nothing leaves r() empty
capture program drop rclear
program define rclear, rclass
    return clear
end

* Run the command line `0' under capture noisily and record it: the return
* code, the messages it printed (emsgs), and, when the return code is 0 or
* the command still posted e(b), r(table), the e() results, the omitted
* terms, the rank of e(V) and e(cat). For gologit2 also the count of
* in-sample rows with a negative predicted probability.
capture program drop efit
program define efit
    display as text _n "==== $C_case ($C_data, $C_model, $C_link, $C_se, $C_wt, $C_tol): `0'"
    * Stata adds .log to a text log's name without an extension, so the
    * temporary log is named with it, and erased after reading
    tempfile msgfile
    tempname T B
    * Only this command's results are read: e() and r() are cleared first
    ereturn clear
    rclear
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    * r(table) is copied at once (without one, the copy is a 1 x 1 missing)
    capture matrix `T' = r(table)
    quietly log close msgs
    prow fit "" "" rc `rc'
    emsgs "`msgfile'.log" `rc'
    erase "`msgfile'.log"
    local posted = 0
    if `rc' != 0 {
        display as text "  return code `rc'"
        * Estimates were posted only if e(b), e(V) and e(cmd) all exist
        * (ologit leaves a stub e(b) after r(148), with neither of the others)
        capture confirm matrix e(b)
        local nob = _rc
        capture confirm matrix e(V)
        if `nob' | _rc | "`e(cmd)'" == "" exit
        local posted = 1
        prow fit "" "" posted_after_error 1
        display as text "  e(b) was posted: recorded"
    }
    * A command that stopped before its table: the table of e(b) and e(V)
    if missing(rownumb(`T', "b")) {
        assert `posted'
        quietly ereturn display
        matrix `T' = r(table)
    }
    assert !missing(rownumb(`T', "b"))
    matrix `B' = e(b)
    global G_EQS ""
    if "`e(cmd)'" == "gologit2" {
        local eqs : coleq `B'
        local eqs : list uniq eqs
        global G_EQS "`eqs'"
    }
    post_table coef `T'
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank k_cat converged ic {
        prow fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce {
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
    capture matrix `C' = e(cat)
    if _rc == 0 {
        forvalues j = 1/`=colsof(`C')' {
            prow fit "`j'" "" cat `C'[1,`j']
        }
    }
    display as text "  N = " e(N) ", converged = " e(converged) ", iterations = " e(ic) ", rank of e(V) = " ///
        scalar(E_RANK_V) " of " colsof(`B') "; `e(chi2type)' chi2(" e(df_m) ") = " %21.0g e(chi2) "; omitted:`omitted'"
    if "`e(cmd)'" == "gologit2" {
        local J = e(k_cat)
        local vl ""
        forvalues j = 1/`J' {
            tempvar p`j'
            local vl "`vl' `p`j''"
        }
        capture quietly predict double `vl' if e(sample)
        if _rc {
            assert `posted'
            prow neg "" "" n_negative .
            display as text "  no prediction after the error"
        }
        else {
            local cond "0"
            foreach v of local vl {
                local cond "`cond' | `v' < 0"
            }
            quietly count if e(sample) & (`cond')
            prow neg "" "" n_negative r(N)
            display as text "  in-sample rows with a negative predicted probability: " r(N)
        }
    }
    global G_EQS ""
end

* brant, detail after the current ologit fit, under capture noisily, with
* its messages (emsgs; rows labeled model brant)
capture program drop ebrant
program define ebrant
    display as text _n "==== $C_case: brant, detail"
    tempfile msgfile
    tempname M C D P
    rclear
    quietly log using "`msgfile'.log", text name(msgs) replace
    capture noisily brant, detail
    local rc = _rc
    * brant's results are read before emsgs replaces r()
    if `rc' == 0 {
        scalar `C' = r(chi2)
        scalar `D' = r(df)
        scalar `P' = r(p)
        matrix `M' = r(ivtests)
    }
    quietly log close msgs
    prow brant "_all" "" rc `rc'
    emsgs "`msgfile'.log" `rc'
    erase "`msgfile'.log"
    if `rc' != 0 exit
    prow brant "_all" "" chi2 scalar(`C')
    prow brant "_all" "" df scalar(`D')
    prow brant "_all" "" p scalar(`P')
    local rn : rownames `M'
    forvalues i = 1/`=rowsof(`M')' {
        local ri : word `i' of `rn'
        canon `ri'
        prow brant "`r(name)'" "" chi2 `M'[`i',1]
        prow brant "`r(name)'" "" p `M'[`i',2]
    }
end

* The row count and sum of a constructed variable, or its count in each
* category (`kind' = cat), so the R tests can confirm their copy
capture program drop edata
program define edata
    args v kind
    global C_case "data"
    global C_model ""
    global C_link ""
    global C_se ""
    global C_wt ""
    global C_tol ""
    quietly summarize `v'
    prow data "`v'" "" n r(N)
    prow data "`v'" "" sum r(sum)
    if "`kind'" == "cat" {
        quietly levelsof `v', local(vals)
        foreach c of local vals {
            quietly count if `v' == `c'
            prow data "`v'" "`c'" count r(N)
        }
    }
end

* ============================================================ sim_ordinal
use "validation/data/sim_ordinal.dta", clear
assert _N == 2000
global C_data "ord"
tabulate y_ord

* The edge variables ---------------------------------------------------------------
generate byte y2 = 1 + (y_ord >= 4)
generate byte y_const = 1
generate double y_half = y_ord / 2 + 0.25
generate double y_gap = y_ord^2
generate double y_neg = y_ord - 3
generate int y25 = 5 * (y_ord - 1) + 1 + mod(_n - 1, 5)
generate int y120 = 24 * (y_ord - 1) + 1 + mod(_n - 1, 24)
label define fedge 0 "Edge base" 1 "Low income" 2 "Middle income" 3 "High income" 4 "Edge only"
generate byte f_low = cond(y_ord == 1 & x1 > 0, 4, f1)
generate byte f_high = cond(y_ord == 5 & x1 < 0, 4, f1)
generate byte f_low0 = cond(y_ord == 1 & x1 > 0, 0, f1)
generate byte f_high0 = cond(y_ord == 5 & x1 < 0, 0, f1)
generate byte f_mid = cond(y_ord == 3 & x1 > 1, 4, f1)
label values f_low f_high f_low0 f_high0 f_mid fedge
generate byte fm2 = f_mid == 2
generate byte fm3 = f_mid == 3
generate byte fm4 = f_mid == 4
generate double x_low = cond(y_ord == 1, -10 + x1 / 10, x1)
generate double x_high = cond(y_ord == 5, 10 + x1 / 10, x1)
generate double x_ord = 10 * y_ord + x1 / 10
generate double x_quasi = cond((y_ord == 2 & x1 > 2) | (y_ord == 3 & x1 < -2), 25, 10 * y_ord + x1 / 10)
generate double s_comb = x1 + x2
generate byte y_comb = 1 + (s_comb > -1) + (s_comb > -0.3) + (s_comb > 0.3) + (s_comb > 1)
generate double xa = round(x1)
generate double xb = round(x2)
generate byte y_qc = cond(xa + xb < 0, 1, cond(xa + xb > 0, 5, min(max(y_ord, 2), 4)))
generate double x3 = x1 + x2
generate double x1_miss = cond(_n <= 25, ., x1)
generate double w_miss = cond(inrange(_n, 26, 45), ., w)
generate double w_zero = cond(inrange(_n, 46, 65), 0, w)
generate double w_neg = cond(inrange(_n, 66, 85), -1, w)
generate double w_all = cond(inrange(_n, 26, 45), ., cond(inrange(_n, 46, 65), 0, cond(inrange(_n, 66, 85), -1, w)))
generate double w_times10 = 10 * w
generate byte w_one = 1
foreach g in 3 5 6 {
    generate byte g`g' = mod(cluster_id - 1, `g') + 1
}
generate byte one_clust = 1

* Checks of the constructions (each must hold, or the case does not test
* what it names)
quietly count if f_low == 4
assert r(N) > 0
quietly summarize y_ord if f_low == 4
assert r(min) == 1 & r(max) == 1
quietly summarize y_ord if f_high == 4
assert r(min) == 5 & r(max) == 5
quietly summarize y_ord if f_mid == 4
assert r(min) == 3 & r(max) == 3 & r(N) > 0
* f_mid's indicators, for gologit2's npl(): fm2, fm3 and fm4 are f_mid's
* levels 2, 3 and 4 against level 1, and fm4's rows are all in category 3, so
* fm4 separates the binary splits y > 1 and y > 2 (all its rows above) and
* y > 3 and y > 4 (all below)
quietly count if fm2 + fm3 + fm4 != (f_mid != 1)
assert r(N) == 0
quietly count if fm4 != (f_mid == 4) | fm3 != (f_mid == 3) | fm2 != (f_mid == 2)
assert r(N) == 0
forvalues j = 1/4 {
    quietly count if fm4 == 1 & (y_ord > `j') != (`j' < 3)
    assert r(N) == 0
}
* x_low separates the binary split y > 1: every row of category 1 lies below
* every other row (asserted below with x_high), and it overlaps across the
* other splits, so only equation 1 is unbounded when x_low varies
forvalues j = 2/4 {
    quietly summarize x_low if y_ord <= `j'
    local a = r(max)
    quietly summarize x_low if y_ord > `j'
    assert `a' > r(min)
}
quietly summarize x_low if y_ord == 1
local a = r(max)
quietly summarize x_low if y_ord > 1
assert `a' < r(min)
quietly summarize x_high if y_ord == 5
local a = r(min)
quietly summarize x_high if y_ord < 5
assert `a' > r(max)
forvalues j = 1/4 {
    quietly summarize x_ord if y_ord == `j'
    local a = r(max)
    quietly summarize x_ord if y_ord == `j' + 1
    assert `a' < r(min)
    quietly summarize x_quasi if y_ord == `j'
    local a = r(max)
    quietly summarize x_quasi if y_ord == `j' + 1
    if `j' == 2 assert `a' == r(min)
    else assert `a' < r(min)
}
quietly count if (y_ord == 2 & x1 > 2)
assert r(N) > 0
quietly count if (y_ord == 3 & x1 < -2)
assert r(N) > 0
quietly levelsof y25
assert r(r) == 25
quietly levelsof y120
assert r(r) == 120
tabulate y_comb
tabulate y_qc
tabulate f_mid y_ord

foreach v in y2 y_const y25 y120 f_low f_high f_low0 f_high0 f_mid fm2 fm3 fm4 y_comb y_qc {
    edata `v' cat
}
foreach v in y_half y_gap y_neg x_low x_high x_ord x_quasi s_comb xa xb x3 x1_miss w_miss w_zero w_neg w_all w_times10 {
    edata `v'
}
global C_data "ord"

* The outcome ---------------------------------------------------------------------
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    setc two_cat ord `cmd' `link' oim none tight
    efit `cmd' y2 x1 x2 i.f1, `TOL'
    setc const ord `cmd' `link' oim none tight
    efit `cmd' y_const x1 x2 i.f1, `TOL'
    foreach v in y_ord y_half y_gap y_neg {
        setc recode ord `cmd' `link' oim none tight
        global C_case "recode_`v'"
        efit `cmd' `v' x1 x2 i.f1, `TOL'
    }
    setc empty_cat ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1 x2 i.f1 if y_ord != 3, `TOL'
    foreach v in y25 y120 {
        setc many_cat_`v' ord `cmd' `link' oim none tight
        efit `cmd' `v' x1 x2 i.f1, `TOL'
    }
}

* Perfect prediction by a factor level ---------------------------------------------
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    foreach f in f_low f_high f_low0 f_high0 {
        local lev = cond(inlist("`f'", "f_low0", "f_high0"), 0, 4)
        setc `f' ord `cmd' `link' oim none default
        efit `cmd' y_ord x1 x2 i.`f'
        setc `f' ord `cmd' `link' oim none tight
        efit `cmd' y_ord x1 x2 i.`f', `TOL'
        * the module's result: the fit without the level's rows
        setc `f'_kept ord `cmd' `link' oim none tight
        efit `cmd' y_ord x1 x2 i.`f' if `f' != `lev', `TOL'
    }
    setc f_mid ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1 x2 i.f_mid, `TOL'
    if "`cmd'" == "ologit" {
        setc f_mid ord brant logit oim none tight
        ebrant
    }
}

* Separation by covariates -----------------------------------------------------------
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    foreach tol in default tight {
        local topt = cond("`tol'" == "tight", "`TOL'", "")
        setc x_low ord `cmd' `link' oim none `tol'
        efit `cmd' y_ord x_low x2 i.f1, `topt'
        setc x_high ord `cmd' `link' oim none `tol'
        efit `cmd' y_ord x_high x2 i.f1, `topt'
        setc x_ord ord `cmd' `link' oim none `tol'
        efit `cmd' y_ord x_ord x2 i.f1, `topt'
        setc x_quasi ord `cmd' `link' oim none `tol'
        efit `cmd' y_ord x_quasi x2 i.f1, `topt'
        setc comb ord `cmd' `link' oim none `tol'
        efit `cmd' y_comb x1 x2 i.f1, `topt'
        setc comb_q ord `cmd' `link' oim none `tol'
        efit `cmd' y_qc xa xb i.f1, `topt'
    }
}

* Negative controls for the combination rule ------------------------------------------
* nc1: row 1 duplicated, the copy placed first, with x1 = 120 and y_ord = 5
preserve
expand 2 in 1, generate(dup)
generate long order = cond(dup, 0, _n)
sort order
assert dup[1] == 1 & _N == 2001
replace x1 = 120 in 1
replace y_ord = 5 in 1
generate double x1e5 = x1 * 1e5
generate double x1_nc = x1
generate byte y_nc = y_ord
edata x1_nc
edata x1e5
edata y_nc cat
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    setc nc1 ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1 x2 i.f1, `TOL'
    setc nc2 ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1e5 x2 i.f1, `TOL'
}
restore

* The model ----------------------------------------------------------------------------
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    setc no_pred ord `cmd' `link' oim none tight
    efit `cmd' y_ord, `TOL'
    setc no_pred ord `cmd' `link' robust none tight
    efit `cmd' y_ord, vce(robust) `TOL'
    setc no_pred ord `cmd' `link' cluster none tight
    efit `cmd' y_ord, vce(cluster cluster_id) `TOL'
    setc no_pred ord `cmd' `link' cluster w tight
    efit `cmd' y_ord [pweight = w], vce(cluster cluster_id) `TOL'
    setc collinear ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1 x2 i.f1 x3, `TOL'
    foreach g in 3 5 6 {
        setc few_clust_g`g' ord `cmd' `link' cluster none tight
        efit `cmd' y_ord x1 x2 i.f1, vce(cluster g`g') `TOL'
    }
    setc one_clust ord `cmd' `link' cluster none tight
    efit `cmd' y_ord x1 x2 i.f1, vce(cluster one_clust) `TOL'
}

* Rows and weights ---------------------------------------------------------------------
foreach cmd in ologit oprobit {
    local link = cond("`cmd'" == "ologit", "logit", "probit")
    setc x1_miss ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1_miss x2 i.f1, `TOL'
    foreach wv in w_miss w_zero w_neg w_all {
        setc `wv' ord `cmd' `link' cluster `wv' tight
        efit `cmd' y_ord x1 x2 i.f1 [pweight = `wv'], vce(cluster cluster_id) `TOL'
        * the module's result: the rows with a positive weight
        setc `wv'_kept ord `cmd' `link' cluster `wv' tight
        efit `cmd' y_ord x1 x2 i.f1 [pweight = `wv'] if `wv' > 0 & !missing(`wv'), vce(cluster cluster_id) `TOL'
    }
    setc w_oim ord `cmd' `link' oim w tight
    efit `cmd' y_ord x1 x2 i.f1 [pweight = w], vce(oim) `TOL'
    setc w_novce ord `cmd' `link' default w tight
    efit `cmd' y_ord x1 x2 i.f1 [pweight = w], `TOL'
    foreach v in robust cluster {
        local vce = cond("`v'" == "cluster", "vce(cluster cluster_id)", "vce(robust)")
        setc w_times10 ord `cmd' `link' `v' w_times10 tight
        efit `cmd' y_ord x1 x2 i.f1 [pweight = w_times10], `vce' `TOL'
        setc w_one ord `cmd' `link' `v' w_one tight
        efit `cmd' y_ord x1 x2 i.f1 [pweight = w_one], `vce' `TOL'
        setc w_one_unw ord `cmd' `link' `v' none tight
        efit `cmd' y_ord x1 x2 i.f1, `vce' `TOL'
    }
    setc empty ord `cmd' `link' oim none tight
    efit `cmd' y_ord x1 x2 i.f1 if x1 > 100, `TOL'
}

* More than 20 categories: gologit2 (O3g) ------------------------------------------------
setc many_cat_y25 ord gologit2 logit oim none tight
efit gologit2 y25 x1 x2 i.f1, npl(x2) `TOL'
setc many_cat_y25_force ord gologit2 logit oim none tight
efit gologit2 y25 x1 x2 i.f1, npl(x2) force `TOL'

* Separation only in the generalized model (O3g) -------------------------------------
* Under proportional odds these are finite (x_low and f_mid above). When x_low
* varies across thresholds, its equation-1 coefficient is unbounded. fm4's
* rows lie wholly above or below every split; gologit2's handling of fm4 is
* recorded for O3g.
foreach link in logit probit {
    foreach tol in default tight {
        local topt = cond("`tol'" == "tight", "`TOL'", "")
        setc gsep_x_low_npl ord gologit2 `link' oim none `tol'
        efit gologit2 y_ord x_low x2 i.f1, npl(x_low) link(`link') `topt'
        setc gsep_x_low_full ord gologit2 `link' oim none `tol'
        efit gologit2 y_ord x_low x2 i.f1, link(`link') `topt'
        setc gsep_f_mid_npl ord gologit2 `link' oim none `tol'
        efit gologit2 y_ord x1 x2 fm2 fm3 fm4, npl(fm2 fm3 fm4) link(`link') `topt'
        setc gsep_f_mid_full ord gologit2 `link' oim none `tol'
        efit gologit2 y_ord x1 x2 fm2 fm3 fm4, link(`link') `topt'
    }
}

* ======================================================== sim_ordinal_npo (O3g)
use "validation/data/sim_ordinal_npo.dta", clear
assert _N == 2000
global C_data "npo"
generate double u_c = normal(x1)
generate double q1 = invlogit(2.2 + 1.5 * x2)
generate double q2 = min(q1, invlogit(1.0 + 0.5 * x2))
generate double q3 = min(q2, invlogit(-0.5 - 0.5 * x2))
generate double q4 = min(q3, invlogit(-2.2 - 1.5 * x2))
generate byte y_cross = 1 + (u_c < q1) + (u_c < q2) + (u_c < q3) + (u_c < q4)
tabulate y_cross
edata y_cross cat
global C_data "npo"
foreach link in logit probit {
    foreach tol in default tight {
        local topt = cond("`tol'" == "tight", "`TOL'", "")
        setc cross npo gologit2 `link' oim none `tol'
        efit gologit2 y_cross x2, link(`link') `topt'
        setc neg150 npo gologit2 `link' oim none `tol'
        efit gologit2 y_ord x1 x2 i.f1 in 1/150, link(`link') `topt'
    }
}

* Save, without replace ---------------------------------------------------------------
frame F_edge {
    label data "Stata `c(stata_version)' ordered regression edge cases (script 21)"
    note: Written by validation/21_stata_ordinal_edge_behavior.do on `c(current_date)'.
    count
    save "`target'"
}

log close edge
