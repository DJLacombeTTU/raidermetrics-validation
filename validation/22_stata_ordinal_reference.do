* 22_stata_ordinal_reference.do
*
* Stata references for the ordered regression analysis (ORDINAL_SPEC.md,
* Section 4, The reference grid). For logit and probit, under model-based
* (OIM), robust and clustered standard errors, unweighted and with
* [pweight=w]:
*   ologit / oprobit on sim_ordinal (proportional odds), and on
*     sim_ordinal_npo (the null of the LR constraint tests);
*   the generalized ordered model on sim_ordinal_npo, x2 varying (model
*     npl) and every predictor varying (model full), fit by Stata's ml with
*     the lf2 evaluator below (analytic scores and Hessian): the reference;
*   gologit2 on the same data, npl(x2) and fully generalized (models
*     npl_gologit2 and full_gologit2): a reported cross-check, not a
*     reference. It fits with numerical derivatives (ml model lf), which
*     leave it about 5e-7 from the maximum; that grows to about 1e-5 in
*     off-diagonal covariances, z values and p-values (O2 dry run). It also
*     divides its weighted log likelihoods by the mean weight
*     (gologit2.ado, lines 386-392).
* each with its coefficient table and e(V), e() results, odds ratios (logit),
* margins, dydx(*), margins, dydx(*) atmeans (nlcom for the ml reference) and
* margins f1 for every outcome, and estat ic. Under OIM with the logit link and no weights, SPost13's
* brant, detail, with oparallel's overall statistic as a cross-check. For the
* generalized models, the Wald test of the constraints under every case
* (test), and under OIM the LR test against ologit/oprobit, from the two log
* likelihoods (the ml reference) or lrtest, force (gologit2).
*
* The ml reference (programs ordgen_lf2, ordgen_p, ordgen_fit, ordgen):
*   P(y > j) = F(theta_j), theta_j = x'b_j + c_j, j = 1 .. J - 1: gologit2's
*   form, so P(y <= j) = F(kappa_j - x'b_j) with kappa_j = -c_j. Equation j
*   is named eq<j>; under npl the predictors other than x2 share one b
*   through constraints. ml maximize at the tolerances below, with ml's own
*   vce(). Checks before anything is saved (asserted, and quoted in the
*   log): the gradient at the solution below 1e-10 in every element; the log
*   likelihood equal to gologit2's (multiplied by the mean weight when
*   weighted) within 1e-12; the estimates equal to gologit2's within 1e-6.
*   AMEs and predicted probabilities come from Stata's margins, through the
*   predict program ordgen_p and e(marginsdefault) (every outcome), with
*   margins' delta-method SEs. The MEMs come from nlcom on closed-form
*   expressions at the means (program ordgen_mem): margins, dydx(*) atmeans
*   nests two numerical derivatives, which left its MEM SEs up to 7e-7 from
*   R's analytic ones in the O2 dry run. Its MEMs are kept as block
*   mem_margins, reported only.
* All of this Stata code, the ml evaluator included, is validation-only: it
* lives in validation/, which is never part of the module, and nothing from
* it ships.
* The edge cases are not here: script 21 writes its own reference file,
* stata_ordreg_edge_behavior.dta. This do-file's files are never modified
* after it runs.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\22_stata_ordinal_reference.do'
*     -WorkingDirectory <repository root> -Wait
*
* Add-ons (as script 19): SPost13's brant, oparallel and gologit2 from
* the ado folder (RAIDERMETRICS_STATA_ADO, by default
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado;
* validation/stata_ado_lib.do), put
* first on the ado-path with adopath ++ (the owner's PLUS holds SPost13 and
* an older gologit2; all three are installed into the ado folder by the
* setup in ORDINAL_SPEC.md, "Installing the commands on a new machine").
* The do-file stops unless all three are read from the ado folder and
* brant.ado's, oparallel.ado's and gologit2.ado's SHA-256 are the values
* ORDINAL_SPEC records (computed with Windows' certutil), and it installs
* nothing.
*
* Reads   validation/data/sim_ordinal.dta and validation/data/sim_ordinal_npo.dta
*         (written by script 20)
* Writes  validation/output/22_stata_ordinal_reference.log
*         validation/reference/stata_ordreg_<family>.dta, one file per quantity family:
*           coef   r(table) of each fit: b, se, z, pvalue, ll, ul
*           vcov   e(V) of each fit, and r(V) of each margins and nlcom call
*           fit    e() scalars and strings, and the sum of weights
*           or     r(table) of ologit, or and gologit2, or (logit only)
*           ame    r(table) of margins, dydx(*)
*           mem    r(table) and r(at) of margins, dydx(*) atmeans; for the ml
*                  reference, nlcom's r(table) and the means (block mem),
*                  and margins' r(table) as block mem_margins
*           pm     r(table) of margins f1
*           ic     estat ic, r(S)
*           brant  brant, detail: r(chi2), r(df), r(p) and r(ivtests); the
*                  per-predictor df is r(df) divided by the number of
*                  predictors (the display's df column is not returned);
*                  oparallel's r(chi2_b) as quantity chi2_oparallel
*           ctest  the constraint tests: wald (test) and lr (from the log
*                  likelihoods; for gologit2, lrtest, force)
*
* With RAIDERMETRICS_REF_DIR set, every file it writes goes to the folder that
* variable names instead (a rerun, which leaves the committed files untouched).
*
* Every file has the same columns. The first six name the fit: case ("main"),
* data (ord: sim_ordinal; npo: sim_ordinal_npo), model (po, npl, full), link
* (logit, probit), se_type (oim, robust, cluster) and weights (none, w). Then
* block, term and col (canonical names, below), quantity, value (double, full
* precision) and strvalue (for string results such as e(chi2type)). model is
* po, npl or full for the references, and npl_gologit2 or full_gologit2 for
* the cross-check.
* Canonical names (program canon):
*   proportional odds   x1, x2, 1.f1 (the base), 2.f1, 3.f1, cut1 ... cut4
*   generalized         eq<j>:<term>, j the position of the equation in
*                       e(b), so eq1:x1, eq1:_cons, ... (ml and gologit2)
*   margins             <term>:out<m> for dydx and atmeans (x1:out1,
*                       2.f1:out3), <level>.f1:out<m> for margins f1
* Base and omitted markers (b, n, o) are dropped from factor levels and
* outcomes. Each file's data label names its family.
*
* All fits use tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)
* (ORDINAL_SPEC.md, Section 1, Estimation; script 19, parts h and j).
* Reference files are immutable (CLAUDE.md, hard rule 1): the
* do-file stops before computing anything if any target file exists, collects
* every result in frames, and saves all files at the end without replace.

version 19
clear all
set more off

local TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
local ref : env RAIDERMETRICS_REF_DIR
local outdir "validation/output"
if "`ref'" != "" local outdir = subinstr("`ref'", "\", "/", .)
if "`ref'" == "" local ref "validation/reference"
local ref = subinstr("`ref'", "\", "/", .)
local families "coef vcov fit or ame mem pm ic brant ctest"

foreach f of local families {
    capture confirm file "`ref'/stata_ordreg_`f'.dta"
    if _rc == 0 {
        display as error "`ref'/stata_ordreg_`f'.dta exists; reference files are never overwritten"
        exit 602
    }
}

capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/22_stata_ordinal_reference.log", replace text name(ref)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "Options on every fit: `TOL'"

* ---------------------------------------------------------------- packages
include "validation/stata_ado_lib.do"
rm_check_ado oparallel "`sha_oparallel'" "`adodir'"
rm_check_ado gologit2 "`sha_gologit2'" "`adodir'"
which brant
which oparallel
which gologit2
foreach cmd in brant oparallel gologit2 {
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

foreach f of local families {
    capture frame drop F_`f'
    frame create F_`f' str12 case str4 data str14 model str8 link str8 se_type str4 weights str12 block ///
        str40 term str40 col str24 quantity double value str32 strvalue
}

* Post one row to frame `fr', labeled with the current fit (globals C_*).
* `value' must be an expression without spaces.
capture program drop prow
program define prow
    args fr block term col quantity value strvalue
    frame post `fr' ("$C_case") ("$C_data") ("$C_model") ("$C_link") ("$C_se") ("$C_wt") ("`block'") ///
        ("`term'") ("`col'") ("`quantity'") (`value') ("`strvalue'")
end

* The canonical name of a column of e(b), e(V), r(table) or a margins result.
* $G_EQS holds gologit2's equation names in order (empty for ologit/oprobit).
capture program drop canon
program define canon, rclass
    args t
    local eq ""
    local nm "`t'"
    if ustrregexm("`t'", "^([^:]*):(.*)$") {
        local eq = ustrregexs(1)
        local nm = ustrregexs(2)
    }
    * margins f1: <outcome>._predict#<level>.f1
    if ustrregexm("`t'", "^([0-9]+)[a-z]*\._predict#([0-9]+)[a-z]*\.f1$") {
        return local name = ustrregexs(2) + ".f1:out" + ustrregexs(1)
        exit
    }
    * a factor level without its markers
    if ustrregexm("`nm'", "^([0-9]+)[a-z]*\.(.+)$") local nm = ustrregexs(1) + "." + ustrregexs(2)
    * margins dydx: <term>:<outcome>._predict
    if ustrregexm("`nm'", "^([0-9]+)\._predict$") {
        local o = ustrregexs(1)
        local tm "`eq'"
        if ustrregexm("`tm'", "^([0-9]+)[a-z]*\.(.+)$") local tm = ustrregexs(1) + "." + ustrregexs(2)
        return local name "`tm':out`o'"
        exit
    }
    * thresholds: /cut1 or /:cut1
    if "`eq'" == "/" | substr("`nm'", 1, 1) == "/" {
        return local name = subinstr("`nm'", "/", "", 1)
        exit
    }
    * gologit2 equations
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
    args fr block T
    local names : colfullnames `T'
    local k = colsof(`T')
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        if missing(`i') continue
        forvalues j = 1/`k' {
            local tj : word `j' of `names'
            canon `tj'
            prow `fr' `block' "`r(name)'" "" `q' `T'[`i',`j']
        }
    }
end

* Post every element of the square matrix `V'
capture program drop post_vcov
program define post_vcov
    args fr block V
    local rn : rowfullnames `V'
    local cn : colfullnames `V'
    local k = rowsof(`V')
    forvalues i = 1/`k' {
        local ri : word `i' of `rn'
        canon `ri'
        local r1 "`r(name)'"
        forvalues j = 1/`k' {
            local cj : word `j' of `cn'
            canon `cj'
            prow `fr' `block' "`r1'" "`r(name)'" V `V'[`i',`j']
        }
    }
end

* Post the e() results of the current fit
capture program drop post_fit
program define post_fit
    args wvar
    foreach s in N N_clust ll ll_0 chi2 df_m p r2_p rank k_cat converged ic max_gradient polish_steps {
        prow F_fit fit "" "" `s' e(`s')
    }
    foreach s in chi2type vce vcetype wtype {
        prow F_fit fit "" "" `s' . "`e(`s')'"
    }
    if "`wvar'" != "" {
        quietly summarize `wvar' if e(sample), meanonly
        local sw = r(sum)
    }
    else local sw = e(N)
    prow F_fit fit "" "" sum_w `sw'
end

* Every block for the current fit: coefficients, e(V), e(), odds ratios
* (logit), the three margins calls and estat ic. `cmd' replays the fit with
* the or option.
capture program drop post_all
program define post_all
    args cmd wvar
    tempname T V A S
    matrix `T' = r(table)
    matrix `V' = e(V)
    post_table F_coef coef `T'
    post_vcov F_vcov coef `V'
    post_fit `wvar'
    if "$C_link" == "logit" {
        `cmd', or
        matrix `T' = r(table)
        post_table F_or or `T'
    }
    margins, dydx(*)
    matrix `T' = r(table)
    matrix `V' = r(V)
    post_table F_ame ame `T'
    post_vcov F_vcov ame `V'
    * MEMs: nlcom for the ml reference (ordgen_mem), margins otherwise
    if "`cmd'" == "ordgen" ordgen_mem `wvar'
    else {
        margins, dydx(*) atmeans
        matrix `T' = r(table)
        matrix `V' = r(V)
        matrix `A' = r(at)
        post_table F_mem mem `T'
        post_vcov F_vcov mem `V'
        local an : colfullnames `A'
        forvalues j = 1/`=colsof(`A')' {
            local tj : word `j' of `an'
            canon `tj'
            prow F_mem mem "`r(name)'" "" at `A'[1,`j']
        }
    }
    margins f1
    matrix `T' = r(table)
    matrix `V' = r(V)
    post_table F_pm pm `T'
    post_vcov F_vcov pm `V'
    estat ic
    matrix `S' = r(S)
    local sn : colnames `S'
    forvalues j = 1/`=colsof(`S')' {
        local sj : word `j' of `sn'
        prow F_ic ic "" "" `sj' `S'[1,`j']
    }
end

* The Brant test after the current ologit fit (logit, OIM, unweighted), and
* oparallel's overall statistic as a cross-check
capture program drop post_brant
program define post_brant
    brant, detail
    tempname M
    matrix `M' = r(ivtests)
    local k = rowsof(`M')
    prow F_brant brant "_all" "" chi2 r(chi2)
    prow F_brant brant "_all" "" df r(df)
    prow F_brant brant "_all" "" p r(p)
    local dfv = r(df) / `k'
    local rn : rownames `M'
    forvalues i = 1/`k' {
        local ri : word `i' of `rn'
        canon `ri'
        prow F_brant brant "`r(name)'" "" chi2 `M'[`i',1]
        prow F_brant brant "`r(name)'" "" p `M'[`i',2]
        prow F_brant brant "`r(name)'" "" df `dfv'
    }
    oparallel
    prow F_brant brant "_all" "" chi2_oparallel r(chi2_b)
end

* The Wald test of the constraints after the current generalized fit:
* x2's coefficients equal across the equations (npl), or every predictor's
* (full)
capture program drop post_wald
program define post_wald
    args model
    if "`model'" == "npl" test [#1]x2 = [#2]x2 = [#3]x2 = [#4]x2
    else {
        test [#1]x1 = [#2]x1 = [#3]x1 = [#4]x1
        test [#1]x2 = [#2]x2 = [#3]x2 = [#4]x2, accumulate
        test [#1]2.f1 = [#2]2.f1 = [#3]2.f1 = [#4]2.f1, accumulate
        test [#1]3.f1 = [#2]3.f1 = [#3]3.f1 = [#4]3.f1, accumulate
    }
    prow F_ctest ctest "wald" "" chi2 r(chi2)
    prow F_ctest ctest "wald" "" df r(df)
    prow F_ctest ctest "wald" "" p r(p)
end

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
    ml maximize, `tolopts'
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
    forvalues r = 1/5 {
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

* Post a perturbed coefficient vector for the Richardson check below
capture program drop ord_postb
program define ord_postb, eclass
    args b
    ereturn post `b'
end

* The ml reference's MEMs by nlcom (ORDINAL_SPEC.md, exception 3). Each MEM
* is a closed-form function of _b[] at the means of x1, x2 and the levels of
* f1 over e(sample) (weighted means when weighted). With theta_j = x'b_j +
* c_j at the means and P_m = F(theta_{m-1}) - F(theta_m), F(theta_0) = 1,
* F(theta_J) = 0:
*   x1, x2:        dP_m/dx = f(theta_{m-1}) b_{m-1,x} - f(theta_m) b_{m,x}
*   level l of f1: P_m(f1 = l) - P_m(f1 = base), x1 and x2 at their means
* nlcom gives each MEM and its delta-method SE through testnl's Jacobian of
* these closed forms, one central difference per coefficient, where margins,
* dydx(*) atmeans nests two numerical derivatives. Checks, quoted in the log
* and asserted:
*   nlcom's Jacobian (testnl's g(), the one nlcom uses) against a Richardson
*   Jacobian of the same expressions (4 central differences from h =
*   1e-3 max(|b|, 1), h halved each time, 3 extrapolations; unchanged with
*   h = 1e-4 |b|): the SEs within 1e-7 (relative). testnl takes one central
*   difference per coefficient, with a step that changes the expression by
*   1e-6 to 1e-5, so its SEs are good to about 1e-8 (9.8e-9 in a test fit);
*   nlcom's estimates and SEs against margins, dydx(*) atmeans within 1e-6
*   (relative; absolute 1e-8 below 1e-6), margins' numerical error, so the
*   expressions are the same quantity; the means equal to margins' r(at).
* The margins MEMs are posted as block mem_margins (reported, not judged).
capture program drop ordgen_mem
program define ordgen_mem
    args wvar
    local J = e(k_cat)
    local E = `J' - 1
    local wopt = cond("`wvar'" != "", "[aweight=`wvar']", "")
    tempvar touse
    quietly generate byte `touse' = e(sample)
    * the means: x1, x2 and the share of each level of f1
    foreach v in x1 x2 {
        tempname m_`v'
        quietly summarize `v' `wopt' if `touse', meanonly
        scalar `m_`v'' = r(mean)
    }
    quietly levelsof f1 if `touse', local(levs)
    local base : word 1 of `levs'
    foreach l of local levs {
        tempvar d
        tempname m_f`l'
        quietly generate double `d' = (f1 == `l')
        quietly summarize `d' `wopt' if `touse', meanonly
        scalar `m_f`l'' = r(mean)
    }
    * theta_j at the means (th<j>), and with f1 set to level l (th<j>_<l>)
    forvalues j = 1/`E' {
        local core "_b[eq`j':x1]*`m_x1' + _b[eq`j':x2]*`m_x2' + _b[eq`j':_cons]"
        local th`j' "`core'"
        foreach l of local levs {
            local th`j'_`l' "`core'"
            if `l' != `base' {
                local th`j' "`th`j'' + _b[eq`j':`l'.f1]*`m_f`l''"
                local th`j'_`l' "`th`j'_`l'' + _b[eq`j':`l'.f1]"
            }
        }
    }
    if "`e(ord_link)'" == "logit" {
        local F "invlogit(@)"
        local f "(invlogit(@)*invlogit(-(@)))"
    }
    else {
        local F "normal(@)"
        local f "normalden(@)"
    }
    * the expressions ex<k>, their nlcom names and canonical names
    local K = 0
    local spec ""
    local tspec ""
    local cnames ""
    forvalues m = 1/`J' {
        local ma = `m' - 1
        foreach v in x1 x2 {
            local a "0"
            local c "0"
            if `m' > 1 {
                local a : subinstr local f "@" "(`th`ma'')", all
                local a "`a'*_b[eq`ma':`v']"
            }
            if `m' <= `E' {
                local c : subinstr local f "@" "(`th`m'')", all
                local c "`c'*_b[eq`m':`v']"
            }
            local ++K
            local ex`K' "(`a') - (`c')"
            local spec `"`spec' (`v'_o`m': `ex`K'')"'
            local tspec `"`tspec' (`ex`K'' = 0)"'
            local cnames "`cnames' `v':out`m'"
        }
        foreach l of local levs {
            if `l' == `base' continue
            foreach s in `l' `base' {
                local a`s' "1"
                local c`s' "0"
                if `m' > 1 local a`s' : subinstr local F "@" "(`th`ma'_`s'')", all
                if `m' <= `E' local c`s' : subinstr local F "@" "(`th`m'_`s'')", all
            }
            local ++K
            local ex`K' "((`a`l'') - (`c`l'')) - ((`a`base'') - (`c`base''))"
            local spec `"`spec' (f`l'_o`m': `ex`K'')"'
            local tspec `"`tspec' (`ex`K'' = 0)"'
            local cnames "`cnames' `l'.f1:out`m'"
        }
    }
    * nlcom, and the rows of the reference
    tempname T V G b0 Vb
    nlcom `spec'
    matrix `T' = r(table)
    matrix `V' = r(V)
    assert colsof(`T') == `K'
    foreach q in b se z pvalue ll ul {
        local i = rownumb(`T', "`q'")
        forvalues k = 1/`K' {
            local nk : word `k' of `cnames'
            prow F_mem mem "`nk'" "" `q' `T'[`i',`k']
        }
    }
    forvalues r = 1/`K' {
        local nr : word `r' of `cnames'
        forvalues k = 1/`K' {
            local nk : word `k' of `cnames'
            prow F_vcov mem "`nr'" "`nk'" V `V'[`r',`k']
        }
    }
    foreach v in x1 x2 {
        prow F_mem mem "`v'" "" at `m_`v''
    }
    foreach l of local levs {
        prow F_mem mem "`l'.f1" "" at `m_f`l''
    }
    * nlcom's Jacobian: testnl's g(), checked to be the one behind r(V)
    matrix `b0' = e(b)
    matrix `Vb' = e(V)
    quietly testnl `tspec', g(`G')
    mata: st_numscalar("ORD_C", mreldif(st_matrix("`G'") * st_matrix("`Vb'") * st_matrix("`G'")', st_matrix("`V'")))
    assert scalar(ORD_C) < 1e-14
    * margins, dydx(*) atmeans: the same quantities by margins' numerical
    * derivatives, posted as mem_margins and compared
    tempname T2 A2
    margins, dydx(*) atmeans
    matrix `T2' = r(table)
    matrix `A2' = r(at)
    post_table F_mem mem_margins `T2'
    local an : colfullnames `A2'
    forvalues j = 1/`=colsof(`A2')' {
        local tj : word `j' of `an'
        canon `tj'
        local nm "`r(name)'"
        if strpos("`nm'", ".f1") {
            local l = substr("`nm'", 1, strpos("`nm'", ".") - 1)
            local mv "`m_f`l''"
        }
        else local mv "`m_`nm''"
        assert reldif(`A2'[1,`j'], scalar(`mv')) < 1e-13
    }
    local mnames : colfullnames `T2'
    local maxrb = 0
    local maxrs = 0
    local nmatch = 0
    forvalues j = 1/`=colsof(`T2')' {
        local tj : word `j' of `mnames'
        canon `tj'
        local k : list posof "`r(name)'" in cnames
        if `k' == 0 continue
        local ++nmatch
        foreach q in b se {
            local i1 = rownumb(`T', "`q'")
            local i2 = rownumb(`T2', "`q'")
            local mg = `T2'[`i2',`j']
            local nl = `T'[`i1',`k']
            local dq = cond(abs(`mg') < 1e-6, abs(`nl' - `mg') * 100, abs(`nl' - `mg') / abs(`mg'))
            if "`q'" == "b" local maxrb = max(`maxrb', `dq')
            else local maxrs = max(`maxrs', `dq')
        }
    }
    assert `nmatch' == `K'
    * Richardson Jacobian of the same expressions, at e(b)
    tempname Gr bp Fp Fm D0 D1 D2 D3 A0 A1 A2r B0 B1
    local p = colsof(`b0')
    forvalues i = 0/3 {
        matrix `D`i'' = J(`K', `p', 0)
    }
    matrix `Fp' = J(1, `K', 0)
    matrix `Fm' = J(1, `K', 0)
    _estimates hold ORD_HOLD, copy
    forvalues j = 1/`p' {
        local bj = `b0'[1,`j']
        local h0 = 1e-3 * max(abs(`bj'), 1)
        forvalues i = 0/3 {
            local h = `h0' / 2^`i'
            foreach s in p m {
                matrix `bp' = `b0'
                matrix `bp'[1,`j'] = `bj' + cond("`s'" == "p", `h', -`h')
                ord_postb `bp'
                forvalues k = 1/`K' {
                    scalar ORD_S = `ex`k''
                    matrix `F`s''[1,`k'] = scalar(ORD_S)
                }
            }
            forvalues k = 1/`K' {
                matrix `D`i''[`k',`j'] = (`Fp'[1,`k'] - `Fm'[1,`k']) / (2 * `h')
            }
        }
    }
    _estimates unhold ORD_HOLD
    assert "`e(cmd)'" == "ordgen"
    quietly count if e(sample)
    assert r(N) == e(N)
    matrix `A0' = (1/3) * (4 * `D1' - `D0')
    matrix `A1' = (1/3) * (4 * `D2' - `D1')
    matrix `A2r' = (1/3) * (4 * `D3' - `D2')
    matrix `B0' = (1/15) * (16 * `A1' - `A0')
    matrix `B1' = (1/15) * (16 * `A2r' - `A1')
    matrix `Gr' = (1/63) * (64 * `B1' - `B0')
    mata: ord_jac_check("`G'", "`Gr'", "`Vb'", "`T'")
    display as result "CHECK MEM nlcom $C_data $C_model $C_link $C_se $C_wt: Jacobian vs Richardson max abs diff " ///
        %9.3e scalar(ORD_JABS) ", SEs max rel diff " %9.3e scalar(ORD_SEREL) ///
        " (nlcom SEs vs G V G' " %9.3e scalar(ORD_SENL) "); vs margins atmeans: estimates " %9.3e `maxrb' ///
        ", SEs " %9.3e `maxrs' " (relative; 100 x absolute below 1e-6)"
    assert scalar(ORD_SEREL) < 1e-7
    assert scalar(ORD_SENL) < 1e-12
    assert `maxrb' < 1e-6 & `maxrs' < 1e-6
end

* The Jacobian check: max |G - Gr|, the largest relative difference of the
* SEs sqrt(diag(G V G')) from Richardson's, and nlcom's SEs against G V G'
mata:
void ord_jac_check(string scalar g, string scalar gr, string scalar v, string scalar t)
{
    real matrix G, Gr, V, T
    real colvector sn, sr
    G = st_matrix(g); Gr = st_matrix(gr); V = st_matrix(v); T = st_matrix(t)
    sn = sqrt(diagonal(G * V * G'))
    sr = sqrt(diagonal(Gr * V * Gr'))
    st_numscalar("ORD_JABS", max(abs(G - Gr)))
    st_numscalar("ORD_SEREL", max(abs(sn - sr) :/ sr))
    st_numscalar("ORD_SENL", max(abs(T[2, .]' - sn) :/ sn))
}
end

* The categories of each dataset, as script 20 drew them
use "validation/data/sim_ordinal.dta", clear
assert _N == 2000
local i = 0
foreach c in 196 463 726 462 153 {
    local ++i
    quietly count if y_ord == `i'
    assert r(N) == `c'
}
use "validation/data/sim_ordinal_npo.dta", clear
assert _N == 2000
local i = 0
foreach c in 207 457 701 502 133 {
    local ++i
    quietly count if y_ord == `i'
    assert r(N) == `c'
}

global C_case "main"
foreach link in logit probit {
    local pcmd = cond("`link'" == "logit", "ologit", "oprobit")
    global C_link "`link'"
    foreach spec in oim robust cluster pw_robust pw_cluster {
        local wt = cond(substr("`spec'", 1, 3) == "pw_", "[pweight=w]", "")
        local wvar = cond("`wt'" != "", "w", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "vce(cluster cluster_id)", cond("`v'" == "robust", "vce(robust)", ""))
        global C_se "`v'"
        global C_wt = cond("`wt'" == "", "none", "w")

        * Proportional odds on sim_ordinal ------------------------------------
        use "validation/data/sim_ordinal.dta", clear
        global C_data "ord"
        global C_model "po"
        global G_EQS ""
        display as text _n "==== ord po, `link', `spec'"
        `pcmd' y_ord x1 x2 i.f1 `wt', `vce' `TOL'
        assert e(converged) == 1
        post_all `pcmd' `wvar'
        if "`link'" == "logit" & "`spec'" == "oim" {
            quietly `pcmd' y_ord x1 x2 i.f1, `TOL'
            post_brant
        }

        * sim_ordinal_npo ------------------------------------------------------
        use "validation/data/sim_ordinal_npo.dta", clear
        global C_data "npo"
        if "`spec'" == "oim" {
            global C_model "po"
            global G_EQS ""
            display as text _n "==== npo po, `link', oim"
            `pcmd' y_ord x1 x2 i.f1, `TOL'
            assert e(converged) == 1
            local ll_po_`link' = e(ll)
            post_all `pcmd'
            estimates store po
            if "`link'" == "logit" {
                quietly estimates restore po
                post_brant
            }
        }
        foreach model in npl full {
            local nplopt = cond("`model'" == "npl", "npl(x2)", "")
            local nvary = cond("`model'" == "npl", 1, 4)

            * The reference: ml with the lf2 evaluator
            global C_model "`model'"
            global G_EQS "eq1 eq2 eq3 eq4"
            display as text _n "==== npo `model', `link', `spec': ml reference"
            ordgen_fit y_ord x1 x2 i.f1 `wt', model(`model') vary(x2) link(`link') `vce' tolopts(`TOL')
            assert e(k_cat) == 5
            ordgen
            local ll_ml = e(ll)
            local gmax_ml = e(max_gradient)
            local conv_ml = e(converged)
            local polish_ml = e(polish_steps)
            tempname Bml
            matrix `Bml' = e(b)
            post_all ordgen `wvar'
            estimates store mlgen
            quietly estimates restore mlgen
            post_wald `model'
            if "`spec'" == "oim" {
                local lr = 2 * (`ll_ml' - `ll_po_`link'')
                local lrdf = 3 * `nvary'
                local lrp = chi2tail(`lrdf', `lr')
                prow F_ctest ctest "lr" "" chi2 `lr'
                prow F_ctest ctest "lr" "" df `lrdf'
                prow F_ctest ctest "lr" "" p `lrp'
            }

            * The cross-check: gologit2
            global C_model "`model'_gologit2"
            global G_EQS ""
            display as text _n "==== npo `model', `link', `spec': gologit2 (cross-check)"
            gologit2 y_ord x1 x2 i.f1 `wt', `nplopt' link(`link') `vce' `TOL'
            assert e(converged) == 1
            assert e(k_cat) == 5
            tempname B
            matrix `B' = e(b)
            local eqs : coleq `B'
            local eqs : list uniq eqs
            global G_EQS "`eqs'"
            * The checks of the ml reference: its gradient, its log likelihood
            * against gologit2's (gologit2 divides by the mean weight), its
            * estimates against gologit2's
            local llg = e(ll)
            if "`wvar'" != "" {
                quietly summarize `wvar' if e(sample), meanonly
                local llg = `llg' * r(mean)
            }
            local rel_ll = reldif(`ll_ml', `llg')
            local rel_b = mreldif(`Bml', `B')
            display as result "CHECK npo `model' `link' `spec': ml converged " `conv_ml' " after " `polish_ml' ///
                " polish steps; max|gradient| = " %9.3e `gmax_ml' "; ll ml = " %21.0g `ll_ml' ///
                ", gologit2 = " %21.0g `llg' ", reldif = " %9.3e `rel_ll' "; mreldif(b, gologit2) = " %9.3e `rel_b'
            assert `conv_ml' == 1 & `gmax_ml' < 1e-10
            assert `rel_ll' < 1e-12
            assert `rel_b' < 1e-6
            post_all gologit2 `wvar'
            estimates store gen
            quietly estimates restore gen
            post_wald `model'
            if "`spec'" == "oim" {
                lrtest po gen, force
                prow F_ctest ctest "lr" "" chi2 r(chi2)
                prow F_ctest ctest "lr" "" df r(df)
                prow F_ctest ctest "lr" "" p r(p)
            }
        }
        global G_EQS ""
    }
}

* Save every file, without replace ----------------------------------------------
local lab_coef  "ologit/oprobit, ml (lf2) and gologit2 coefficient tables, r(table)"
local lab_vcov  "e(V) of each fit, and margins and nlcom r(V)"
local lab_fit   "ologit/oprobit, ml (lf2) and gologit2 e() results and sum of weights"
local lab_or    "ologit, or; ml display, eform(); gologit2, or: r(table)"
local lab_ame   "margins, dydx(*): r(table), every outcome"
local lab_mem   "MEMs: margins atmeans; nlcom at the means for ml (lf2)"
local lab_pm    "margins f1: r(table), every outcome"
local lab_ic    "estat ic: r(S)"
local lab_brant "brant, detail (SPost13) and oparallel r(chi2_b)"
local lab_ctest "constraint tests: test (Wald); LR from the log likelihoods (ml) or lrtest, force (gologit2)"
foreach f of local families {
    frame F_`f' {
        label data "Stata `c(stata_version)' reference, `lab_`f''"
        note: Written by validation/22_stata_ordinal_reference.do on `c(current_date)'; columns case, data, model, link, se_type and weights name each fit.
        save "`ref'/stata_ordreg_`f'.dta"
    }
}

log close ref
