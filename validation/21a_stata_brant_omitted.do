* 21a_stata_brant_omitted.do
*
* Stata's brant, detail when ologit omits a predictor for collinearity
* (ORDINAL_SPEC.md, OD2). On script 21's collinear model brant returns
* incorrect statistics: x1 and x2 come out at about zero with p-values of
* -999, and the overall statistic is smaller than for the same model without
* the omitted term, on the same df. The module's Brant test uses the
* identified slopes, so its reference is the model refit without the omitted
* term (owner decision, 2026-10-29). It runs once: its results file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1). It leaves script 21's file untouched. Run in batch
* mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\21a_stata_brant_omitted.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-on, as scripts 21 and 22: SPost13's brant from
* the ado folder (RAIDERMETRICS_STATA_ADO, by default
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado;
* validation/stata_ado_lib.do), put
* first on the ado-path with adopath ++ (SPost13 is installed there by the
* setup in ORDINAL_SPEC.md, "Installing the commands on a new machine").
* The do-file stops unless brant is read from the ado folder and brant.ado's SHA-256 is
* the value ORDINAL_SPEC records (computed with Windows' certutil), and it
* installs nothing.
*
* Reads   validation/data/sim_ordinal.dta (written by script 20)
* Writes  validation/output/21a_stata_brant_omitted.log
*         validation/reference/stata_ordreg_brant_omitted.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Fits (data sim_ordinal, ologit, OIM, unweighted, tight tolerances
* tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)), each followed by
* brant, detail:
*   collinear   y_ord on x1 x2 i.f1 x3, with x3 = x1 + x2 placed last, as
*               script 21's case collinear: ologit omits x3. Its brant
*               results are recorded as behavior, not as a reference.
*   nox3        the same model without x3: the numeric reference for the
*               module's Brant test on the collinear model.
* A factor predictor's base-level handling is already covered: the Brant
* reference of script 22 (stata_ordreg_brant.dta, case main) includes f1.
*
* Results file: the layout and the recording programs of script 21 (copied
* from it unchanged): one row per value, with the columns case, data, model,
* link, se_type, weights, tol, block, term, col, quantity, value and
* strvalue. For each ologit fit, block fit (rc, the e() scalars, omitted,
* rank_V, cat), block coef (r(table)) and block msg (the messages, with
* last_line when the return code is not 0, and posted_after_error when the
* command still posted e(b), e(V) and e(cmd)). For each brant, detail (rows
* labeled model brant), block brant (rc, then chi2, df and p for _all and
* chi2 and p for each term, read before the messages are read) and block
* msg. Block data holds x3's row count and sum, so the R tests can confirm
* their copy.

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
local target "`refdir'/stata_ordreg_brant_omitted.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/21a_stata_brant_omitted.log", replace text name(edge)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tight tolerances: `TOL'"

* ---------------------------------------------------------------- packages
include "validation/stata_ado_lib.do"
which brant
quietly findfile brant.ado
display as text "  brant is read from `r(fn)'"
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

* ------------------------------------------- script 21's frame and programs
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
generate double x3 = x1 + x2
edata x3

* (a) The collinear model: ologit omits x3; brant's results are behavior
setc collinear ord ologit logit oim none tight
efit ologit y_ord x1 x2 i.f1 x3, `TOL'
assert strpos("`e(omitted)'`: colfullnames e(b)'", "o.x3") > 0
setc collinear ord brant logit oim none tight
ebrant

* (b) The same model without x3: the numeric reference
setc nox3 ord ologit logit oim none tight
efit ologit y_ord x1 x2 i.f1, `TOL'
setc nox3 ord brant logit oim none tight
ebrant

* Save, without replace ---------------------------------------------------------------
frame F_edge {
    label data "Stata `c(stata_version)' brant with an omitted predictor (script 21a)"
    note: Written by validation/21a_stata_brant_omitted.do on `c(current_date)'.
    count
    save "`target'"
}

log close edge
