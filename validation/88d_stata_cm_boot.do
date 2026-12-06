* 88d_stata_cm_boot.do
*
* Stata's parametric bootstrap of the Tobit family's CM statistic
* (DIAGNOSTICS_SPEC.md, Sections 4.2 and 11.3; pipeline 88d), at B = 9,999
* replicates per case: the p-value 88f judges against R's (88e) within the
* binomial bound of Section 11.3, fixed before any run. It runs once: its
* file is a reference file, written without replace, and never modified
* afterwards (CLAUDE.md, hard rule 1).
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\88d_stata_cm_boot.do'
*     -WorkingDirectory <repository root> -Wait
* The environment variable D_REPS, when set, replaces B: for timing only
* (rule 16 from 1.1.0), never for a reference.
*
* Add-ons: none (tobcm's bootstrap is not used: it refits at tobit's default
* tolerance and reports critical values only, Section 10.1, Q-T2).
* Shared programs: validation/terms_stata_lib.do (the long form).
*
* Reads   validation/data/sim_tobit.dta (committed); <datadir>/
*         sim_diag_tobit.dta (script 87a), <datadir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
* Writes  <refdir>/stata_diag_cmboot.dta, <refdir> the folder named by
*         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
*         the log, 88d_stata_cm_boot.log, to validation/output, or to the same
*         folder when RAIDERMETRICS_REF_DIR is set
*
* Cases (family limreg, block boot, case oim), each on x1 x2 f1_2 f1_3:
*   tobit   contrib_pct censored at 0 and 15 (sim_tobit)
*   band    the survey bands contrib_lo, contrib_hi (sim_tobit): each draw
*           mapped to its cell of the grid of the bounds' finite values,
*           0, 3, 6, 10, 15, open below 0 and above 15 (V0-D (a))
*   dskew   yskew censored at 0 and 10 (sim_diag_tobit)
*   dnorm   ynorm censored at 0 and 10 (sim_diag_tobit)
* For each: intreg on the observation intervals at tolerance(1e-14)
* ltolerance(1e-14) nrtolerance(1e-14); the CM statistic from the analytic
* scores (as 88_stata_limreg_diag.do); then for r = 1 .. B, from set seed
* 88400000 + the case's position: y* = xb + sigma rnormal() in row order,
* mapped to the case's intervals, refitted by intreg from the estimate at
* the same tolerances, and its CM*. A refit that fails to converge is left
* out. Quantities: cm, B, B_ok, x (the replicates with CM* >= CM), p =
* (1 + x)/(B_ok + 1) (V1-D); and, reported (block x_boot), the 90th, 95th
* and 99th percentiles of CM*.

version 19
clear all
set more off
set linesize 255

local refdir : env RAIDERMETRICS_REF_DIR
local logdir "validation/output"
if "`refdir'" != "" local logdir = subinstr("`refdir'", "\", "/", .)
global D_DATADIR = cond("`refdir'" != "", "`logdir'", "validation/data")
if "`refdir'" == "" local refdir "validation/reference"
local refdir = subinstr("`refdir'", "\", "/", .)
local target "`refdir'/stata_diag_cmboot.dta"
local reps : env D_REPS
if "`reps'" == "" local reps 9999
else local target "`logdir'/timing_88d_`reps'.dta"
capture confirm file "`target'"
if _rc == 0 {
    display as error "`target' exists; reference files are never overwritten"
    exit 602
}
capture mkdir "`logdir'"
capture log close _all
log using "`logdir'/88d_stata_cm_boot.log", replace text name(ref)
display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)
display "reference folder `refdir'; B = `reps'"
include validation/terms_stata_lib.do
global T_FAM limreg
global T_CASE oim
global TOL "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"

* the CM statistic of the current homoskedastic intreg fit of lo hi on cols,
* returned in r(cm)
capture program drop dcmval
program define dcmval, rclass
    args cols
    tempvar xb zl zu fl fu P dm ds m3 m4 one pt
    quietly predict double `xb', xb
    local s = exp(_b[lnsigma:_cons])
    quietly {
        gen byte `pt' = !missing(lo) & !missing(hi) & lo == hi
        gen double `zl' = cond(missing(lo), 0, (lo - `xb') / `s')
        gen double `zu' = cond(missing(hi), 0, (hi - `xb') / `s')
        gen double `fl' = cond(missing(lo), 0, normalden(`zl'))
        gen double `fu' = cond(missing(hi), 0, normalden(`zu'))
        gen double `P' = cond(missing(lo), normal(`zu'), cond(missing(hi), normal(-`zl'), normal(`zu') - normal(`zl')))
        gen double `dm' = cond(`pt', `zu' / `s', (`fl' - `fu') / (`s' * `P'))
        gen double `ds' = cond(`pt', `zu'^2 - 1, (`zl' * `fl' - `zu' * `fu') / `P')
        gen double `m3' = cond(`pt', `zu'^3, ((`zl'^2 + 2) * `fl' - (`zu'^2 + 2) * `fu') / `P')
        gen double `m4' = cond(`pt', `zu'^4 - 3, ((`zl'^3 + 3 * `zl') * `fl' - (`zu'^3 + 3 * `zu') * `fu') / `P')
        gen double `one' = 1
    }
    local g ""
    local j 0
    foreach c of local cols {
        local ++j
        tempvar g`j'
        quietly gen double `g`j'' = `c' * `dm'
        local g "`g' `g`j''"
    }
    tempname hold
    _estimates hold `hold', restore
    quietly regress `one' `dm' `g' `ds' `m3' `m4', noconstant
    return scalar cm = e(N) - e(rss)
end

* lo, hi of a draw ys for a case
capture program drop dmap
program define dmap
    args kind ys a b
    if "`kind'" == "band" {
        quietly replace lo = cond(`ys' <= 0, ., cond(`ys' <= 3, 0, cond(`ys' <= 6, 3, cond(`ys' <= 10, 6, cond(`ys' <= 15, 10, 15)))))
        quietly replace hi = cond(`ys' <= 0, 0, cond(`ys' <= 3, 3, cond(`ys' <= 6, 6, cond(`ys' <= 10, 10, cond(`ys' <= 15, 15, .)))))
    }
    else {
        * censored at a and b: (., a] below, [b, .) above, the value between
        quietly replace lo = cond(`ys' <= `a', ., cond(`ys' >= `b', `b', `ys'))
        quietly replace hi = cond(`ys' <= `a', `a', cond(`ys' >= `b', ., `ys'))
    }
end

capture program drop dboot
program define dboot
    args spec kind file y a b pos reps
    global T_SPEC `spec'
    global T_MODEL = cond("`kind'" == "band", "interval", "tobit")
    use "`file'", clear
    gen double f1_2 = (f1 == 2)
    gen double f1_3 = (f1 == 3)
    local cols "x1 x2 f1_2 f1_3"
    if "`kind'" == "band" {
        gen double lo = contrib_lo
        gen double hi = contrib_hi
    }
    else {
        gen double lo = cond(`y' <= `a', ., `y')
        gen double hi = cond(`y' >= `b', ., `y')
    }
    quietly intreg lo hi `cols', $TOL
    if !e(converged) error 430
    tempname b0
    matrix `b0' = e(b)
    local s = exp(_b[lnsigma:_cons])
    tempvar xb ys
    quietly predict double `xb', xb
    dcmval "`cols'"
    local cm0 = r(cm)
    tp boot "" "" "" cm `cm0'
    quietly gen double `ys' = .
    tempname pf
    tempfile draws
    postfile `pf' double cm using `draws'
    set seed `=88400000 + `pos''
    local ok 0
    local x 0
    timer clear 1
    timer on 1
    forvalues r = 1/`reps' {
        quietly replace `ys' = `xb' + `s' * rnormal()
        dmap `kind' `ys' `a' `b'
        capture intreg lo hi `cols', from(`b0') $TOL
        if _rc == 0 & e(converged) {
            dcmval "`cols'"
            local ++ok
            if r(cm) >= `cm0' local ++x
            post `pf' (r(cm))
        }
    }
    timer off 1
    postclose `pf'
    quietly timer list 1
    display "`spec': B = `reps', converged `ok', x = `x', " r(t1) " s"
    tp boot "" "" "" B `reps'
    tp boot "" "" "" B_ok `ok'
    tp boot "" "" "" x `x'
    tp boot "" "" "" p `=(1 + `x') / (`ok' + 1)'
    preserve
    use `draws', clear
    quietly _pctile cm, percentiles(90 95 99)
    restore
    tp x_boot "" "" "" c90 r(r1)
    tp x_boot "" "" "" c95 r(r2)
    tp x_boot "" "" "" c99 r(r3)
end

dboot tobit tobit "validation/data/sim_tobit.dta" contrib_pct 0 15 1 `reps'
dboot band band "validation/data/sim_tobit.dta" "" . . 2 `reps'
dboot dskew tobit "$D_DATADIR/sim_diag_tobit.dta" yskew 0 10 3 `reps'
dboot dnorm tobit "$D_DATADIR/sim_diag_tobit.dta" ynorm 0 10 4 `reps'

tsave "`target'"
log close ref
