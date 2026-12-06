* 21b_stata_genordered_edge.do
*
* Stata references for the generalized ordered model's edge cases
* (ORDINAL_SPEC.md, Section 1, Perfect prediction, and Section 5, test 4):
* Stata's ml with script 22's lf2 evaluator (the judged reference for the
* generalized model; exception 3), and gologit2 where a negative-probability
* count is checked against it. It runs once: its results file is a
* reference file, written without replace, and never modified afterwards
* (CLAUDE.md, hard rule 1). It leaves the files of scripts 21, 21a and 22
* untouched. Run in batch mode from the repository root (CLAUDE.md,
* Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\21b_stata_genordered_edge.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons, as script 21: gologit2 from
* the ado folder (RAIDERMETRICS_STATA_ADO, by default
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado;
* validation/stata_ado_lib.do), first
* on the ado-path; the do-file stops unless gologit2 is read from there and
* gologit2.ado's SHA-256 is the value ORDINAL_SPEC records, and it installs
* nothing.
*
* Reads   validation/data/sim_ordinal.dta and validation/data/sim_ordinal_npo.dta
* Writes  validation/output/21b_stata_genordered_edge.log
*         validation/reference/stata_ordreg_gen_edge.dta
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Every fit is ml with the lf2 evaluator, at tolerance(1e-14) ltolerance(1e-14)
* nrtolerance(1e-14), OIM, unweighted, for logit and probit (model ordgen),
* with the polish step of script 22. The cases (data sim_ordinal unless
* marked npo), with the edge variables of script 21:
*   Separation in the generalized model (behavior; the module rejects)
*     gsep_x_low_npl, gsep_x_low_full   x_low varying (npl), and fully
*                 generalized: x_low separates the split y > 1
*     gsep_f_mid_npl, gsep_f_mid_full   fm2, fm3, fm4 varying, and fully
*                 generalized: fm4's rows are all in category 3
*     f_mid_factor   f_mid as a factor, its levels varying
*     neg150      npo, rows 1-150, fully generalized: High income has no row
*                 in category 1
*     comb2       y_c2 = 1 when x1 + x2 < -2.2, otherwise max(y_ord, 2): x1
*                 and x2 together separate the split y > 1, neither alone;
*                 both varying, f1 parallel
*   Identified (numeric references; the module fits)
*     comb2_x1    y_c2 with only x1 varying (x2 and f1 parallel)
*     nc1_x1      script 21's nc1 (row 1 duplicated first, x1 = 120, y_ord = 5)
*                 with x1 varying
*     nc2_x1e5    nc1 with x1 multiplied by 1e5, varying
*     cross       npo, script 21's y_cross on x2, fully generalized: rows
*                 with a negative predicted probability
*     cross2      y_cross2 on x1, fully generalized: cross's construction
*                 on sim_ordinal with the roles of x1 and x2 swapped,
*                 u = normal(x2), q_j from x1; also gologit2, at default and
*                 tight tolerances, for its negative-probability count
*
* Results file: the layout and the recording programs of script 21 (copied
* from it unchanged): blocks fit, coef, msg, data and neg, with rc,
* last_line and posted_after_error. For the ml fits, block fit also holds
* max_gradient and polish_steps, and block neg the count of in-sample rows
* with a negative predicted probability for some category (program eneg).
* Script 22's ml programs are copied with one change: ml maximize runs under
* capture, so that a fit stopping with r(430) is still posted (e(cmd)
* ordgen, no polish step) and recorded, and r(430) is returned at the end.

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
local target "`refdir'/stata_ordreg_gen_edge.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/21b_stata_genordered_edge.log", replace text name(edge)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Tight tolerances: `TOL'"

* ---------------------------------------------------------------- packages
include "validation/stata_ado_lib.do"
rm_check_ado gologit2 "`sha_gologit2'" "`adodir'"
which gologit2
quietly findfile gologit2.ado
display as text "  gologit2 is read from `r(fn)'"
assert strpos(subinstr("`r(fn)'", "\", "/", .), "`adodir'") == 1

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
    * (script 21b: the ml fits, e(cmd) ordgen, have equations too)
    if inlist("`e(cmd)'", "gologit2", "ordgen") {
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


* For an ml fit (e(cmd) ordgen): max_gradient and polish_steps, and the count
* of in-sample rows with a negative predicted probability for some category
capture program drop eneg
program define eneg
    if "`e(cmd)'" != "ordgen" exit
    prow fit "" "" max_gradient e(max_gradient)
    prow fit "" "" polish_steps e(polish_steps)
    local J = e(k_cat)
    local cond "0"
    forvalues j = 1/`J' {
        tempvar p`j'
        quietly predict double `p`j'' if e(sample), outcome(`j')
        local cond "`cond' | `p`j'' < 0"
    }
    quietly count if e(sample) & (`cond')
    prow neg "" "" n_negative r(N)
    display as text "  in-sample rows with a negative predicted probability: " r(N)
end

* ------------------------------------------ script 22's ml programs (copied)

* ------------------------------------------------- the ml reference programs
* The generalized ordered model in gologit2's form,
*   P(y > j) = F(theta_j),  theta_j = x'b_j + c_j,  j = 1 .. E = J - 1,
* so P(y <= j) = F(kappa_j - x'b_j) with kappa_j = -c_j. Equation j is named
* eq<j>. Parallel predictors share one b through constraints. F is the
* logistic or normal cdf, by $ORD_LINK. Validation-only; nothing here ships.

* lf2 evaluator: log likelihood, analytic scores and analytic Hessian.
* For an observation in category k, P = F(theta_{k-1}) - F(theta_k), with
* F(theta_0) = 1 and F(theta_J) = 0:
*   dlnP/dtheta_e         = {f(theta_e) 1(e = k-1) - f(theta_e) 1(e = k)} / P
*   d2lnP/dtheta_e^2      = {f'(theta_e) 1(e = k-1) - f'(theta_e) 1(e = k)} / P - g_e^2
*   d2lnP/dtheta_e dtheta_m = -g_e g_m  (e != m)
capture program drop ordgen_lf2
program define ordgen_lf2
    version 19
    args todo b lnfj
    local E = $ORD_NEQ
    forvalues e = 1/`E' {
        local g`e' : word `=3 + `e'' of `0'
    }
    local H : word `=4 + `E'' of `0'
    if "$ORD_LINK" == "logit" {
        local F  "invlogit(@)"
        local f  "(invlogit(@) * invlogit(-(@)))"
        local df "(invlogit(@) * invlogit(-(@)) * (1 - 2 * invlogit(@)))"
    }
    else {
        local F  "normal(@)"
        local f  "normalden(@)"
        local df "(-(@) * normalden(@))"
    }
    quietly {
        forvalues e = 1/`E' {
            tempvar t`e'
            mleval `t`e'' = `b', eq(`e')
        }
        * a: the bound F(theta_{k-1}); c: the bound F(theta_k)
        tempvar Fa fa da Fc fc dc P
        generate double `Fa' = 1 if $ML_y1 == 1
        generate double `fa' = 0 if $ML_y1 == 1
        generate double `da' = 0 if $ML_y1 == 1
        generate double `Fc' = 0 if $ML_y1 == `E' + 1
        generate double `fc' = 0 if $ML_y1 == `E' + 1
        generate double `dc' = 0 if $ML_y1 == `E' + 1
        forvalues e = 1/`E' {
            local Fe  = subinstr("`F'", "@", "`t`e''", .)
            local fe  = subinstr("`f'", "@", "`t`e''", .)
            local dfe = subinstr("`df'", "@", "`t`e''", .)
            replace `Fa' = `Fe' if $ML_y1 == `e' + 1
            replace `fa' = `fe' if $ML_y1 == `e' + 1
            replace `da' = `dfe' if $ML_y1 == `e' + 1
            replace `Fc' = `Fe' if $ML_y1 == `e'
            replace `fc' = `fe' if $ML_y1 == `e'
            replace `dc' = `dfe' if $ML_y1 == `e'
        }
        generate double `P' = `Fa' - `Fc'
        replace `lnfj' = ln(`P')
        if (`todo' == 0) exit
        forvalues e = 1/`E' {
            replace `g`e'' = (`fa' * ($ML_y1 == `e' + 1) - `fc' * ($ML_y1 == `e')) / `P'
        }
        if (`todo' == 1) exit
        forvalues e = 1/`E' {
            forvalues m = `e'/`E' {
                tempname d`e'_`m'
                if `m' == `e' {
                    mlmatsum `lnfj' `d`e'_`m'' = (`da' * ($ML_y1 == `e' + 1) - `dc' * ($ML_y1 == `e')) / `P' ///
                        - `g`e'' * `g`e'', eq(`e')
                }
                else mlmatsum `lnfj' `d`e'_`m'' = -`g`e'' * `g`m'', eq(`e', `m')
            }
        }
        capture matrix drop `H'
        forvalues e = 1/`E' {
            tempname R
            forvalues m = 1/`E' {
                if `m' >= `e' matrix `R' = nullmat(`R'), `d`e'_`m''
                else matrix `R' = nullmat(`R'), `d`m'_`e'''
            }
            matrix `H' = nullmat(`H') \ `R'
        }
    }
end

* predict after ordgen: pr (the default) for outcome(#), the category index
capture program drop ordgen_p
program define ordgen_p
    version 19
    syntax newvarname [if] [in] [, PR Outcome(integer 1)]
    marksample touse, novarlist
    local E = e(k_cat) - 1
    if `outcome' < 1 | `outcome' > `E' + 1 {
        display as error "outcome() must be 1 to `=`E' + 1'"
        exit 198
    }
    local F = cond("`e(ord_link)'" == "logit", "invlogit(@)", "normal(@)")
    tempvar ta tc
    quietly {
        if `outcome' > 1 {
            _predict double `ta' if `touse', xb equation(#`=`outcome' - 1')
            local Fa = subinstr("`F'", "@", "`ta'", .)
        }
        else local Fa "1"
        if `outcome' <= `E' {
            _predict double `tc' if `touse', xb equation(#`outcome')
            local Fc = subinstr("`F'", "@", "`tc'", .)
        }
        else local Fc "0"
        generate `typlist' `varlist' = (`Fa') - (`Fc') if `touse'
        label variable `varlist' "Pr(`e(depvar)' == `outcome')"
    }
end

* Fit: model npl (only `vary' varies) or full; the outcome must be coded
* 1 .. J. The thresholds-only log likelihood goes to ml through lf0(), so
* e(chi2) is the LR test under OIM and the Wald test otherwise, as for
* gologit2 and ologit.
capture program drop ordgen_fit
program define ordgen_fit, eclass
    version 19
    syntax varlist(fv min=2) [pweight] [, Model(string) Vary(string) Link(string) VCE(passthru) TOLopts(string)]
    gettoken y xs : varlist
    quietly levelsof `y' if !missing(`y'), local(cats)
    local J : word count `cats'
    forvalues j = 1/`J' {
        local cj : word `j' of `cats'
        assert `cj' == `j'
    }
    local E = `J' - 1
    global ORD_NEQ `E'
    global ORD_LINK `link'
    local wexp ""
    if "`weight'" != "" local wexp "[`weight'`exp']"
    * the thresholds-only fit: ll0 = sum_j W_j ln(W_j / W), and the start
    tempvar wv
    if "`weight'" != "" quietly generate double `wv' `exp'
    else quietly generate double `wv' = 1
    marksample touse
    quietly summarize `wv' if `touse', meanonly
    local W = r(sum)
    local ll0 = 0
    local init ""
    local above = `W'
    forvalues j = 1/`J' {
        quietly summarize `wv' if `touse' & `y' == `j', meanonly
        local ll0 = `ll0' + r(sum) * ln(r(sum) / `W')
        local above = `above' - r(sum)
        if `j' < `J' {
            local pj = `above' / `W'
            local cj = cond("`link'" == "logit", logit(`pj'), invnormal(`pj'))
            local init "`init' eq`j':_cons=`cj'"
        }
    }
    * equations and constraints
    local eqs "(eq1: `y' = `xs')"
    forvalues j = 2/`E' {
        local eqs "`eqs' (eq`j': `xs')"
    }
    local clist ""
    if "`model'" == "npl" {
        fvexpand `xs'
        local terms "`r(varlist)'"
        local c = 900
        foreach t of local terms {
            if regexm("`t'", "^[0-9]+b\.") continue
            local isvary : list t in vary
            if `isvary' continue
            forvalues j = 2/`E' {
                local ++c
                constraint define `c' [eq1]`t' = [eq`j']`t'
                local clist "`clist' `c'"
            }
        }
    }
    local copt = cond("`clist'" != "", "constraints(`clist')", "")
    * waldtest(-E): the model test covers every coefficient but the constants
    * of the E equations, as in gologit2
    local mlspec "lf2 ordgen_lf2 `eqs' `wexp' if `touse', `vce' `copt' lf0(`E' `ll0') waldtest(-`E')"
    ml model `mlspec'
    ml init `init'
    * Script 21b: an r(430) stop is recorded, not fatal. The fit is still
    * posted as ordgen, the polish step is skipped, and r(430) is returned
    * at the end.
    capture noisily ml maximize, `tolopts'
    local mlrc = _rc
    if `mlrc' != 0 & `mlrc' != 430 exit `mlrc'
    local conv0 = e(converged)
    local ic0 = e(ic)
    * Polish: if the gradient is not yet below 1e-10 in every element, take
    * plain Newton steps b + g V, with g and V = (-H)^-1 the analytic gradient
    * and inverse Hessian of this evaluator at b (an OIM evaluation, with the
    * weights as iweights so that H is the weighted Hessian; V respects the
    * constraints). ml maximize does not take such a step itself once the
    * gain in the log likelihood, about g'Vg/2, is below the precision of the
    * log likelihood. Then the requested fit is evaluated at the new b with
    * iterate(0). At most five steps.
    local polish_steps = 0
    tempname b1 g1 V1
    local hspec "lf2 ordgen_lf2 `eqs' if `touse', `copt'"
    if "`weight'" != "" local hspec "lf2 ordgen_lf2 `eqs' [iweight`exp'] if `touse', `copt'"
    forvalues r = 1/`=cond(`mlrc' == 0, 5, 0)' {
        mata: st_numscalar("ORD_GMAX", max(abs(st_matrix("e(gradient)"))))
        if scalar(ORD_GMAX) < 1e-10 continue, break
        matrix `b1' = e(b)
        quietly ml model `hspec'
        quietly ml init `b1', copy
        quietly ml maximize, iterate(0)
        matrix `g1' = e(gradient)
        matrix `V1' = e(V)
        matrix `b1' = `b1' + `g1' * `V1'
        ml model `mlspec'
        ml init `b1', copy
        ml maximize, iterate(0)
        local polish_steps = `r'
    }
    mata: st_numscalar("ORD_GMAX", max(abs(st_matrix("e(gradient)"))))
    local gmax = scalar(ORD_GMAX)
    if "`clist'" != "" constraint drop `clist'
    * Base and omitted levels exactly 0 in b and V (as gologit2's
    * basecategoryfix): ml leaves them at about 1e-17
    tempname bb vv om
    matrix `bb' = e(b)
    matrix `vv' = e(V)
    _ms_omit_info `vv'
    matrix `om' = r(omit)
    local k = colsof(`bb')
    forvalues c = 1/`k' {
        if `om'[1, `c'] == 1 {
            matrix `bb'[1, `c'] = 0
            forvalues r = 1/`k' {
                matrix `vv'[`c', `r'] = 0
                matrix `vv'[`r', `c'] = 0
            }
        }
    }
    ereturn repost b = `bb' V = `vv'
    * ml leaves e(ll_0) missing when there are constraints
    ereturn scalar ll_0 = `ll0'
    * Under OIM the model test is the LR test against the thresholds-only fit
    * (ml reports a Wald test when there are constraints); under robust and
    * clustered SEs it stays the Wald test
    if "`e(crittype)'" == "log likelihood" & "`e(chi2type)'" != "LR" {
        ereturn local chi2type "LR"
        ereturn scalar chi2 = 2 * (e(ll) - e(ll_0))
        ereturn scalar p = chi2tail(e(df_m), e(chi2))
    }
    local mdflt ""
    forvalues j = 1/`J' {
        local mdflt "`mdflt' predict(pr outcome(`j'))"
    }
    ereturn local cmd "ordgen"
    ereturn local predict "ordgen_p"
    ereturn local marginsok "default PR Outcome(passthru)"
    ereturn local marginsdefault "`mdflt'"
    ereturn local ord_link "`link'"
    ereturn local ord_model "`model'"
    ereturn scalar k_cat = `J'
    ereturn scalar k_eform = `E'
    ereturn scalar r2_p = 1 - e(ll) / e(ll_0)
    ereturn scalar max_gradient = `gmax'
    * converged: ml maximize converged and the gradient is below 1e-10;
    * ic: ml maximize's iterations (the polish steps are counted apart)
    ereturn scalar converged = (`conv0' == 1 & `gmax' < 1e-10)
    ereturn scalar ic = `ic0'
    ereturn scalar polish_steps = `polish_steps'
    if `mlrc' != 0 exit 430
end

* Replay: ordgen [, or]; or exponentiates every equation (e(k_eform)), the
* constants included, as gologit2, or does
capture program drop ordgen
program define ordgen
    version 19
    syntax [, or]
    if "`e(cmd)'" != "ordgen" error 301
    if "`or'" != "" ml display, eform(Odds ratio)
    else ml display
end


* An ml fit and its replay, so that r(table) is that of the final e(b)
capture program drop ordgen_run
program define ordgen_run
    capture noisily ordgen_fit `0'
    local rc = _rc
    if "`e(cmd)'" == "ordgen" ordgen
    exit `rc'
end

* One ml fit, recorded, with its negative-probability count
capture program drop eord
program define eord
    efit ordgen_run `0'
    eneg
end

* ============================================================ sim_ordinal
use "validation/data/sim_ordinal.dta", clear
assert _N == 2000
global C_data "ord"
label define fedge 0 "Edge base" 1 "Low income" 2 "Middle income" 3 "High income" 4 "Edge only"
generate byte f_mid = cond(y_ord == 3 & x1 > 1, 4, f1)
label values f_mid fedge
generate byte fm2 = f_mid == 2
generate byte fm3 = f_mid == 3
generate byte fm4 = f_mid == 4
generate double x_low = cond(y_ord == 1, -10 + x1 / 10, x1)
generate byte y_c2 = cond(x1 + x2 < -2.2, 1, max(y_ord, 2))
generate double u2 = normal(x2)
generate double r1 = invlogit(2.2 + 1.5 * x1)
generate double r2 = min(r1, invlogit(1.0 + 0.5 * x1))
generate double r3 = min(r2, invlogit(-0.5 - 0.5 * x1))
generate double r4 = min(r3, invlogit(-2.2 - 1.5 * x1))
generate byte y_cross2 = 1 + (u2 < r1) + (u2 < r2) + (u2 < r3) + (u2 < r4)

* Checks of the constructions
* comb2: x1 + x2 separates the split y > 1 completely, and neither x1 nor x2
* alone separates any split
quietly summarize y_c2
assert r(min) == 1 & r(max) == 5
quietly count if (y_c2 == 1) != (x1 + x2 < -2.2)
assert r(N) == 0
foreach v in x1 x2 {
    forvalues j = 1/4 {
        quietly summarize `v' if y_c2 <= `j'
        local lo0 = r(min)
        local hi0 = r(max)
        quietly summarize `v' if y_c2 > `j'
        assert `hi0' > r(min) & `lo0' < r(max)
    }
}
* cross2: every category present
quietly levelsof y_cross2
assert r(r) == 5
tabulate y_c2
tabulate y_cross2
foreach v in y_c2 y_cross2 {
    edata `v' cat
}
foreach v in x_low fm4 {
    edata `v'
}
global C_data "ord"

foreach link in logit probit {
    setc gsep_x_low_npl ord ordgen `link' oim none tight
    eord y_ord x_low x2 i.f1, model(npl) vary(x_low) link(`link') tolopts(`TOL')
    setc gsep_x_low_full ord ordgen `link' oim none tight
    eord y_ord x_low x2 i.f1, model(full) link(`link') tolopts(`TOL')
    setc gsep_f_mid_npl ord ordgen `link' oim none tight
    eord y_ord x1 x2 fm2 fm3 fm4, model(npl) vary(fm2 fm3 fm4) link(`link') tolopts(`TOL')
    setc gsep_f_mid_full ord ordgen `link' oim none tight
    eord y_ord x1 x2 fm2 fm3 fm4, model(full) link(`link') tolopts(`TOL')
    setc f_mid_factor ord ordgen `link' oim none tight
    eord y_ord x1 x2 i.f_mid, model(npl) vary(2.f_mid 3.f_mid 4.f_mid) link(`link') tolopts(`TOL')
    setc comb2 ord ordgen `link' oim none tight
    eord y_c2 x1 x2 i.f1, model(npl) vary(x1 x2) link(`link') tolopts(`TOL')
    setc comb2_x1 ord ordgen `link' oim none tight
    eord y_c2 x1 x2 i.f1, model(npl) vary(x1) link(`link') tolopts(`TOL')
    setc cross2 ord ordgen `link' oim none tight
    eord y_cross2 x1, model(full) link(`link') tolopts(`TOL')
    foreach tol in default tight {
        local topt = cond("`tol'" == "tight", "`TOL'", "")
        setc cross2 ord gologit2 `link' oim none `tol'
        efit gologit2 y_cross2 x1, link(`link') `topt'
    }
}

* nc1 and nc2, as script 21: row 1 duplicated, the copy placed first, with
* x1 = 120 and y_ord = 5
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
global C_data "ord"
foreach link in logit probit {
    setc nc1_x1 ord ordgen `link' oim none tight
    eord y_ord x1 x2 i.f1, model(npl) vary(x1) link(`link') tolopts(`TOL')
    setc nc2_x1e5 ord ordgen `link' oim none tight
    eord y_ord x1e5 x2 i.f1, model(npl) vary(x1e5) link(`link') tolopts(`TOL')
}
restore

* ======================================================== sim_ordinal_npo
use "validation/data/sim_ordinal_npo.dta", clear
assert _N == 2000
global C_data "npo"
generate double u_c = normal(x1)
generate double q1 = invlogit(2.2 + 1.5 * x2)
generate double q2 = min(q1, invlogit(1.0 + 0.5 * x2))
generate double q3 = min(q2, invlogit(-0.5 - 0.5 * x2))
generate double q4 = min(q3, invlogit(-2.2 - 1.5 * x2))
generate byte y_cross = 1 + (u_c < q1) + (u_c < q2) + (u_c < q3) + (u_c < q4)
edata y_cross cat
global C_data "npo"
foreach link in logit probit {
    setc cross npo ordgen `link' oim none tight
    eord y_cross x2, model(full) link(`link') tolopts(`TOL')
}
* neg150: rows 1-150; High income has no row in category 1
preserve
keep in 1/150
quietly count if f1 == 3 & y_ord == 1
assert r(N) == 0
foreach link in logit probit {
    setc neg150 npo ordgen `link' oim none tight
    eord y_ord x1 x2 i.f1, model(full) link(`link') tolopts(`TOL')
}
restore

* Save, without replace ---------------------------------------------------------------
frame F_edge {
    label data "Stata `c(stata_version)' generalized ordered model edge cases (script 21b)"
    note: Written by validation/21b_stata_genordered_edge.do on `c(current_date)'.
    count
    save "`target'"
}

log close edge
