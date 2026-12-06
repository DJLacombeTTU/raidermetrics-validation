* y13_stata_zi_terms.do
*
* Exploratory, for phase Y0 of version 1.3.0 (Part 3, A1 to A3). Nothing it
* writes is a reference file. It writes only to the folder named by the
* environment variable Y13_OUT, which must be set and lie outside the
* repository.
*
* Questions:
*   A1  Which term forms does Stata 19 accept in the inflate() equation of
*       zip and zinb (a covariate product, a factor-by-covariate product, a
*       square, a logged or IHS covariate as a generated variable, the same
*       variable with different terms in the two equations), and how does it
*       label them in e(b)?
*   A2  After each fit, does margins, dydx() differentiate through every
*       column that contains x, in both equations, on each prediction scale
*       (the expected count n, the probability of a structural zero pr, and
*       Pr(y = 0) pr(0))? Checked against a central finite difference
*       computed in this do-file, which also regenerates any generated
*       variable (asinh, ln) so that it shows what margins misses there.
*   A3  For two designs (Z1: a product in inflate(); Z5: different terms in
*       the two equations), ZIP and ZINB, under vce(oim), vce(robust) and
*       vce(cluster cluster_id): e(b), e(V) and the AMEs of x1 and x2 on n,
*       pr and pr(0), for y13_r_zi_prototype.R to compare.
*
* Data: validation/data/sim_count.dta (2,000 rows): late_payments_zi on x1,
* x2 and f1, exposure months_observed, cluster_id (40 clusters).
* Tolerances: tolerance(1e-10) ltolerance(1e-12) nrtolerance(1e-12), with
* iterate(300) (rule 5 from 1.1.0).
* Run in batch from the repository root (CLAUDE.md, Environment):
*   $env:Y13_OUT = "<jamovi_dev>\y0_work\stata"; Start-Process -FilePath
*   "C:\Program Files\Stata19\StataSE-64.exe" -ArgumentList '/e', 'do',
*   'validation\exploration\y13_stata_zi_terms.do' -WorkingDirectory <root> -Wait
* The batch log, y13_stata_zi_terms.log in the repository root, is scanned for
* the serial number and deleted (CONVENTIONS 7).
*
* Writes  <Y13_OUT>/y13_zi_terms_run.log  this script's own log
*         <Y13_OUT>/y13_zi_terms_mat.csv  case,matrix,row,col,value
*         <Y13_OUT>/y13_zi_terms_fd.csv   case,scale,var,margins,fd,se
*         <Y13_OUT>/y13_zi_terms_fit.csv  case,rc,converged,N,ll,ic
version 19
clear all
set more off
local out : env Y13_OUT
if `"`out'"' == "" {
    display as error "Set Y13_OUT to a folder outside the repository."
    exit 198
}
local out = subinstr(`"`out'"', "\", "/", .)
capture log close _all
log using "`out'/y13_zi_terms_run.log", replace text name(own)

use "validation/data/sim_count.dta", clear
capture confirm numeric variable f1
if _rc {
    encode f1, generate(f1n)
    drop f1
    rename f1n f1
}
generate double ash_x2 = asinh(x2)
generate double ln_w = ln(w)
generate double lnexp = ln(months_observed)
local tol "tolerance(1e-10) ltolerance(1e-12) nrtolerance(1e-12) iterate(300)"

tempname fm ff fc
file open `fm' using "`out'/y13_zi_terms_mat.csv", write text replace
file write `fm' "case,matrix,row,col,value" _n
file open `ff' using "`out'/y13_zi_terms_fd.csv", write text replace
file write `ff' "case,scale,var,margins,fd,se" _n
file open `fc' using "`out'/y13_zi_terms_fit.csv", write text replace
file write `fc' "case,rc,converged,N,ll,ic,ncol" _n

capture program drop savemat
program define savemat
    args M case fh
    local r = rowsof(`M')
    local c = colsof(`M')
    local rn : rowfullnames `M'
    local cn : colfullnames `M'
    forvalues i = 1/`r' {
        local a : word `i' of `rn'
        forvalues j = 1/`c' {
            local b : word `j' of `cn'
            file write `fh' "`case',`M',`a',`b'," %24.17g (`M'[`i',`j']) _n
        }
    }
end

* The do-file's own finite difference of a prediction's mean in variable v,
* regenerating the generated variables from x1 and x2
capture program drop fdiff
program define fdiff, rclass
    args v scale
    local h = 1e-5
    preserve
    quietly replace `v' = `v' + `h'
    quietly replace ash_x2 = asinh(x2)
    quietly predict double pp, `scale'
    quietly replace `v' = `v' - 2 * `h'
    quietly replace ash_x2 = asinh(x2)
    quietly predict double pm, `scale'
    quietly generate double d = (pp - pm) / (2 * `h')
    quietly summarize d, meanonly
    return scalar fd = r(mean)
    restore
end

* The cases: name, command, count equation, inflate() list
local c_Z1 "late_payments_zi x1 x2 i.f1, inflate(c.x1##c.x2)"
local c_Z2 "late_payments_zi x1 x2 i.f1, inflate(i.f1##c.x2)"
local c_Z3 "late_payments_zi x1 x2 i.f1, inflate(c.x1##c.x1 x2)"
local c_Z4 "late_payments_zi x1 x2 i.f1, inflate(x1 ash_x2 ln_w)"
local c_Z5 "late_payments_zi c.x1##c.x2 i.f1, inflate(c.x2##c.x2 i.f1)"
local c_Z6 "late_payments_zi c.x1##c.x1 x2 i.f1, inflate(x1 x2)"

foreach cmd in zip zinb {
    foreach k in Z1 Z2 Z3 Z4 Z5 Z6 {
        local vces "oim"
        if inlist("`k'", "Z1", "Z5") local vces "oim robust cluster"
        foreach vce of local vces {
            local vopt "vce(`vce')"
            if "`vce'" == "cluster" local vopt "vce(cluster cluster_id)"
            local case "`cmd'_`k'_`vce'"
            display as text _n "==== `case': `cmd' `c_`k'' exposure(months_observed) `vopt'"
            capture noisily `cmd' `c_`k'' exposure(months_observed) `vopt' `tol'
            local rc = _rc
            if `rc' {
                file write `fc' "`case',`rc',,,,," _n
                continue
            }
            file write `fc' "`case',`rc',`e(converged)',`e(N)'," %24.17g (e(ll)) ",`e(ic)'," (colsof(e(b))) _n
            matrix b = e(b)
            matrix V = e(V)
            savemat b `case' `fm'
            savemat V `case' `fm'
            foreach scale in n pr pr(0) {
                local sname = subinstr(subinstr("`scale'", "(", "", .), ")", "", .)
                capture noisily margins, dydx(x1 x2) predict(`scale')
                if _rc {
                    file write `ff' "`case',`sname',all,rc=`=_rc',," _n
                    continue
                }
                matrix m_`sname' = r(b)
                matrix mV_`sname' = r(V)
                savemat m_`sname' `case' `fm'
                savemat mV_`sname' `case' `fm'
                if "`vce'" == "oim" {
                    foreach v in x1 x2 {
                        fdiff `v' "`scale'"
                        local fd = r(fd)
                        local mg = m_`sname'[1, colnumb(m_`sname', "`v'")]
                        local se = sqrt(mV_`sname'[colnumb(mV_`sname', "`v'"), colnumb(mV_`sname', "`v'")])
                        file write `ff' "`case',`sname',`v'," %24.17g (`mg') "," %24.17g (`fd') "," %24.17g (`se') _n
                    }
                }
            }
        }
    }
}

* A1 extra forms: is a function or a factor x factor accepted in inflate()?
foreach k in "inflate(c.x1#c.x1#c.x1)" "inflate(i.f1#c.x1#c.x2)" "inflate(x1 x2) inflate(x1)" {
    display as text _n "==== form: `k'"
    capture noisily zip late_payments_zi x1 x2 i.f1, `k' exposure(months_observed) `tol'
    file write `fc' `"form `k',`=_rc',,,,,"' _n
    if _rc == 0 {
        matrix b = e(b)
        savemat b form_extra `fm'
    }
}

file close `fm'
file close `ff'
file close `fc'
log close own
